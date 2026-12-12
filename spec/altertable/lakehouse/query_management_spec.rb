# frozen_string_literal: true

require "spec_helper"
require "socket"
require "timeout"
require "uri"

RSpec.describe Altertable::Lakehouse::Client, "query management transport" do
  class QueryManagementServer
    attr_reader :port, :requests

    def initialize(body:, status: 200)
      @server = TCPServer.new("127.0.0.1", 0)
      @port = @server.addr[1]
      @requests = Queue.new
      @thread = Thread.new do
        socket = @server.accept
        begin
          request_line = socket.gets.strip
          headers = {}
          while (line = socket.gets) && line != "\r\n"
            name, value = line.split(":", 2)
            headers[name.downcase] = value.strip
          end
          request_body = socket.read(headers.fetch("content-length", "0").to_i)
          @requests << [request_line, headers, request_body]
          json = body.to_json
          socket.write("HTTP/1.1 #{status} Response\r\nContent-Type: application/json\r\nContent-Length: #{json.bytesize}\r\nConnection: close\r\n\r\n#{json}")
        ensure
          socket.close
        end
      end
    end

    def stop
      @thread.kill
      @thread.join
      @server.close
    end
  end

  let(:query_id) { "03dc0291-ca25-439b-ab3c-4d76b6cd0892" }
  let(:query_log) do
    {
      "uuid" => query_id, "query" => "SELECT 1", "client_interface" => "HTTP",
      "start_time" => "2026-10-21T12:47:00Z", "end_time" => nil,
      "duration_ms" => nil, "session_id" => nil, "stats" => nil,
      "error" => nil, "visible" => true, "requested_by" => nil,
      "user_agent" => nil, "threads" => 32, "fingerprint" => "fingerprint",
      "session_catalog" => "catalog", "session_schema" => "main"
    }
  end

  def serve(body, adapter, status: 200)
    @server = QueryManagementServer.new(body: body, status: status)
    described_class.new(
      username: "user", password: "pass", adapter: adapter,
      base_url: "http://127.0.0.1:#{@server.port}", timeout: 2, proxy: nil
    )
  end

  def request
    Timeout.timeout(3) { @server.requests.pop }
  end

  after { @server&.stop }

  it "sends explain bindings separately from the original SQL" do
    statement = "SELECT $region WHERE $active OR $cutoff IS NULL"
    params = { "region" => "Côte d'Ivoire", "active" => false, "cutoff" => nil }
    client = serve({ statement: statement, tables: [] }, :net_http)

    client.explain(statement: statement, params: params, include_plan: true)

    line, _, body = request
    expect(line).to eq("POST /explain HTTP/1.1")
    expect(JSON.parse(body)).to eq("statement" => statement, "params" => params, "include_plan" => true)
  end

  %i[faraday httpx net_http].each do |adapter|
    context "with #{adapter}" do
      it "cancels using only the query ID, forwarding authentication and custom headers" do
        client = serve({ cancelled: true, message: "cancelled" }, adapter)
        result = client.cancel_query(query_id, headers: { "X-Request-ID" => "request-1" })

        expect(result.cancelled).to be(true)
        expect(result.message).to eq("cancelled")
        line, headers, body = request
        expect(line).to eq("DELETE /query/#{query_id} HTTP/1.1")
        expect(headers["authorization"]).to eq("Basic dXNlcjpwYXNz")
        expect(headers["x-request-id"]).to eq("request-1")
        expect(body).to eq("")
      end

      it "omits an explicitly nil legacy session ID" do
        client = serve({ cancelled: false, message: "already finished" }, adapter)
        result = client.cancel_query(query_id, session_id: nil)

        expect(result.cancelled).to be(false)
        expect(request.first).to eq("DELETE /query/#{query_id} HTTP/1.1")
      end

      it "preserves the optional legacy session ID and its URL encoding" do
        client = serve({ cancelled: true, message: "cancelled" }, adapter)
        client.cancel_query(query_id, session_id: "old session/+&")

        line = request.first
        method, target = line.split(" ")
        expect(method).to eq("DELETE")
        uri = URI.parse(target)
        expect(uri.path).to eq("/query/#{query_id}")
        expect(URI.decode_www_form(uri.query)).to eq([["session_id", "old session/+&"]])
      end

      it "decodes flat zero progress and all query-log metadata" do
        body = query_log.merge("percentage" => 0, "rows_processed" => 0, "total_rows" => 100)
        log = serve(body, adapter).get_query(query_id)

        expect(request.first).to eq("GET /query/#{query_id} HTTP/1.1")
        expect(log.client_interface).to eq("HTTP")
        expect(log.progress.percentage).to eql(0.0)
        expect(log.progress.rows_processed).to eq(0)
        expect(log.progress.total_rows).to eq(100)
        expect([log.threads, log.fingerprint, log.session_catalog, log.session_schema]).to eq([32, "fingerprint", "catalog", "main"])
        expect(log.stats).to be_nil
        expect(log.session_id).to be_nil
      end

      it "retains the base URL and JSON body for non-streaming POST requests" do
        client = serve({ valid: true, statement: "SELECT 1", connections_errors: {} }, adapter)
        result = client.validate(statement: "SELECT 1")

        expect(result.valid).to be(true)
        line, headers, body = request
        expect(line).to eq("POST /validate HTTP/1.1")
        expect(headers["content-type"]).to eq("application/json")
        expect(JSON.parse(body)).to eq("statement" => "SELECT 1")
      end

      it "accepts a finished query without progress" do
        body = query_log.merge("end_time" => "2026-10-21T12:47:01Z", "duration_ms" => 1000)
        log = serve(body, adapter).get_query(query_id)

        expect(log.progress).to be_nil
        expect(log.duration_ms).to eq(1000)
      end

      { 400 => Altertable::Lakehouse::BadRequestError,
        401 => Altertable::Lakehouse::AuthError,
        404 => Altertable::Lakehouse::ApiError }.each do |status, error|
        it "surfaces cancellation HTTP #{status} through the existing error type" do
          client = serve({ error: "query unavailable" }, adapter, status: status)

          expect { client.cancel_query(query_id) }.to raise_error(error)
          expect(request.first).to eq("DELETE /query/#{query_id} HTTP/1.1")
        end
      end
    end
  end
end
