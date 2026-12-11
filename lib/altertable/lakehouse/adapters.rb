module Altertable
  module Lakehouse
    module Adapters
      Response = Struct.new(:status, :body, :headers)

      class Base
        def initialize(base_url:, timeout:, open_timeout:, headers: {}, **options)
          @base_url = base_url
          @timeout = timeout
          @open_timeout = open_timeout
          @headers = headers
          @options = options
        end

        def get(path, body: nil, params: {}, headers: {}, &_block)
          raise NotImplementedError
        end

        def post(path, body: nil, params: {}, headers: {}, &_block)
          raise NotImplementedError
        end

        def delete(path, body: nil, params: {}, headers: {}, &_block)
          raise NotImplementedError
        end
      end

      class FaradayAdapter < Base
        def initialize(base_url:, timeout:, open_timeout:, headers: {}, **options)
          super
          require "faraday"
          require "faraday/retry"
          require "faraday/net_http"

          @conn = Faraday.new(url: @base_url) do |f|
            @headers.each { |k, v| f.headers[k] = v }
            f.options.timeout = @timeout
            f.options.open_timeout = @open_timeout
            f.request :retry, max: 3, interval: 0.05, backoff_factor: 2
            f.proxy = options[:proxy] if options.key?(:proxy)
            f.adapter Faraday.default_adapter
          end
        end

        def get(path, body: nil, params: {}, headers: {}, &_block) # rubocop:disable Lint/UnusedMethodArgument
          resp = @conn.get(path, params, headers)
          wrap_response(resp)
        rescue Faraday::ConnectionFailed => e
          raise Altertable::Lakehouse::NetworkError, e.message
        rescue Faraday::TimeoutError => e
          raise Altertable::Lakehouse::TimeoutError, e.message
        end

        def post(path, body: nil, params: {}, headers: {}, &block)
          resp = @conn.post(path) do |req|
            req.params = params if params
            req.headers = req.headers.merge(headers) unless headers.empty?
            req.body = body
            # Faraday 2 passes the env, whose status is set before the first chunk.
            req.options.on_data = proc { |chunk, _received, env| block.call(chunk, env&.status) } if block_given?
          end
          wrap_response(resp)
        rescue Faraday::ConnectionFailed => e
          raise Altertable::Lakehouse::NetworkError, e.message
        rescue Faraday::TimeoutError => e
          raise Altertable::Lakehouse::TimeoutError, e.message
        end

        def delete(path, body: nil, params: {}, headers: {}, &_block) # rubocop:disable Lint/UnusedMethodArgument
          resp = @conn.delete(path, params, headers)
          wrap_response(resp)
        rescue Faraday::ConnectionFailed => e
          raise Altertable::Lakehouse::NetworkError, e.message
        rescue Faraday::TimeoutError => e
          raise Altertable::Lakehouse::TimeoutError, e.message
        end

        private

        def wrap_response(resp)
          Response.new(resp.status, resp.body, resp.headers)
        end
      end

      class HttpxAdapter < Base
        def initialize(base_url:, timeout:, open_timeout:, headers: {}, **options)
          super
          require "httpx"
          # Configure retries plugin if available or implement manual retries?
          # Httpx has built-in retries via plugin.
          http_options = {
            timeout: { operation_timeout: @timeout, connect_timeout: @open_timeout },
            headers: @headers,
            base_url: @base_url
          }
          http_options[:proxy] = options[:proxy] if options.key?(:proxy)
          @client = HTTPX.plugin(:retries).plugin(:stream).with(**http_options)
        end

        def get(path, body: nil, params: {}, headers: {}, &_block) # rubocop:disable Lint/UnusedMethodArgument
          resp = @client.with(headers: headers).get(request_url(path), params: params)
          wrap_response(resp)
        end

        def post(path, body: nil, params: {}, headers: {}, &)
          client = @client.with(headers: headers)
          if block_given?
            stream_post(client, path, body: body, params: params, &)
          else
            resp = client.post(request_url(path), body: body, params: params)
            wrap_response(resp)
          end
        end

        def delete(path, body: nil, params: {}, headers: {}, &_block) # rubocop:disable Lint/UnusedMethodArgument
          resp = @client.with(headers: headers).delete(request_url(path), params: params)
          wrap_response(resp)
        end

        private

        # The stream plugin drops the base_url origin for all requests, even
        # when this particular call is not streaming.
        def request_url(path)
          "#{@base_url.to_s.chomp('/')}#{path}"
        end

        # Yields body chunks as they arrive instead of buffering the body.
        def stream_post(client, path, body:, params:, &block)
          url = request_url(path)
          # It also sets a 60s operation timeout, so restore the configured
          # one. operation_timeout bounds each wait on the socket (a late
          # response or a stalled stream), like Net::HTTP's read_timeout. The
          # plugin's infinite read_timeout stays: on a stream it would cap the
          # whole response.
          timeout = { operation_timeout: @timeout, connect_timeout: @open_timeout }
          response = client.request("POST", url, body: body, params: params, stream: true, timeout: timeout)
          begin
            response.each { |chunk| block.call(chunk, response.status) }
          rescue HTTPX::HTTPError => e
            # Raised once a 4xx/5xx body has been streamed to the block.
            return Response.new(e.response.status, nil, e.response.headers)
          rescue HTTPX::TimeoutError => e
            raise Altertable::Lakehouse::TimeoutError, e.message
          rescue HTTPX::Error => e
            raise Altertable::Lakehouse::NetworkError, e.message
          end
          Response.new(response.status, nil, response.headers)
        end

        def wrap_response(resp)
          if resp.is_a?(HTTPX::ErrorResponse)
            raise Altertable::Lakehouse::NetworkError, resp.error.message
          end
          Response.new(resp.status, resp.to_s, resp.headers)
        end
      end

      class NetHttpAdapter < Base
        def initialize(base_url:, timeout:, open_timeout:, headers: {}, **options)
          super
          require "net/http"
          require "uri"
          @uri = URI.parse(@base_url)
        end

        def get(path, body: nil, params: {}, headers: {}, &) # rubocop:disable Lint/UnusedMethodArgument
          request(Net::HTTP::Get, path, params: params, headers: headers, &)
        end

        def post(path, body: nil, params: {}, headers: {}, &)
          request(Net::HTTP::Post, path, body: body, params: params, headers: headers, &)
        end

        def delete(path, body: nil, params: {}, headers: {}, &) # rubocop:disable Lint/UnusedMethodArgument
          request(Net::HTTP::Delete, path, params: params, headers: headers, &)
        end

        private

        def request(klass, path, body: nil, params: {}, headers: {}, &block)
          # Construct full URI for request
          uri = URI.join(@uri, path)
          uri.query = URI.encode_www_form(params) unless params.nil? || params.empty?

          req = klass.new(uri)
          @headers.merge(headers).each { |k, v| req[k] = v }
          req.body = body if body

          # Net::HTTP start
          start_args = [uri.host, uri.port]
          start_args << @options[:proxy] if @options.key?(:proxy)
          Net::HTTP.start(*start_args, use_ssl: uri.scheme == "https", open_timeout: @open_timeout, read_timeout: @timeout) do |http|
            if block_given?
              http.request(req) do |response|
                # Stream the body if block is given
                if response.is_a?(Net::HTTPSuccess)
                  response.read_body do |chunk|
                    block.call(chunk, response.code.to_i)
                  end
                end
                # Return wrapped response (body might be empty if consumed?)
                # If we consumed the body with read_body, response.body is nil.
                # But our Response struct expects body. For streaming, we might not need body in the Response if block handled it.
                return Response.new(response.code.to_i, response.body, response.to_hash) 
              end
            else
              resp = http.request(req)
              Response.new(resp.code.to_i, resp.body, resp.to_hash)
            end
          end
        rescue SocketError, Net::OpenTimeout, Net::ReadTimeout => e
          raise Altertable::Lakehouse::NetworkError, e.message
        end
      end
    end
  end
end
