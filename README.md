# Altertable Lakehouse Ruby Client

Official Ruby client for the [Altertable Lakehouse API](https://altertable.ai/docs).

## Installation

Add to your Gemfile:

```ruby
gem 'altertable-lakehouse'
```

And run:

    $ bundle install

Or install it yourself as:

    $ gem install altertable-lakehouse

## Quick Start

```ruby
require "altertable/lakehouse"

# Initialize with credentials
client = Altertable::Lakehouse::Client.new(
  username: "your_username",
  password: "your_password"
)

# Append a row
client.append(
  catalog: "main",
  schema: "public",
  table: "events",
  payload: { user_id: 123, event: "signup", timestamp: Time.now.iso8601 },
  sync: true
)

# Query data
result = client.query_all(
  statement: "SELECT * FROM main.public.events WHERE age >= $min_age",
  params: { "min_age" => 25 }
)
result[:rows].each { |row| puts row }
```

## API Reference

### Initialization

Supports Basic Authentication via username/password or pre-encoded token.

```ruby
# 1. Username/Password
client = Altertable::Lakehouse::Client.new(
  username: "your_username",
  password: "your_password",
  base_url: "https://api.altertable.ai", # Optional
  timeout: 10, # Optional
  open_timeout: 5, # Optional
  proxy: nil # Optional; omit to honor HTTP(S)_PROXY, or pass nil/a custom proxy URL to override
)

# 2. Pre-encoded Basic Auth Token
client = Altertable::Lakehouse::Client.new(
  basic_auth_token: "dXNlcm5hbWU6cGFzc3dvcmQ=" # base64(username:password)
)

# 3. Environment Variables
# Set ALTERTABLE_USERNAME and ALTERTABLE_PASSWORD
# OR set ALTERTABLE_BASIC_AUTH_TOKEN
client = Altertable::Lakehouse::Client.new
```

### `append`

Appends one or more rows to a table.

```ruby
# Single row
client.append(
  catalog: "main",
  schema: "public",
  table: "events",
  payload: { user_id: 123, event: "signup" }
)

# Batch append
client.append(
  catalog: "main",
  schema: "public",
  table: "events",
  payload: [
    { user_id: 123, event: "click" },
    { user_id: 456, event: "view" }
  ]
)

# Asynchronous append with task polling
resp = client.append(
  catalog: "main",
  schema: "public",
  table: "events",
  payload: { user_id: 789 },
  sync: false
)

if resp.task_id
  task = client.get_task(resp.task_id)
  puts task.status
end
```

### `query_all`

Executes a SQL query and returns all rows in memory (accumulated).

```ruby
result = client.query_all(
  statement: "SELECT * FROM main.public.events LIMIT 10",
  cache: true
)

puts result[:metadata] # Hash
puts result[:columns]  # Array of ColumnDescriptor (#name, #type)
puts result[:columns].first.type # e.g. "INTEGER"
result[:rows].each do |row|
  puts row
end
```

### `query` (Streaming)

Executes a SQL query and streams rows efficiently for large result sets.

```ruby
result = client.query(
  statement: "SELECT * FROM main.public.events"
)

# Note: metadata/columns are available after iteration starts
result.each do |row|
  puts row
end
```

### `upload`

Uploads a file (CSV, Parquet, etc.) to create, append, or overwrite a table.

```ruby
File.open("data.csv", "rb") do |file|
  client.upload(
    catalog: "main",
    schema: "public",
    table: "events",
    mode: "append",
    file_io: file
  )
end
```

### `upsert`

Upserts a file by matching rows on a primary key.

```ruby
File.open("updates.csv", "rb") do |file|
  client.upsert(
    catalog: "main",
    schema: "public",
    table: "events",
    primary_key: "id",
    file_io: file
  )
end
```

### `get_query`

Retrieves information about a query execution. Progress is decoded from the response's
top-level fields; finished queries may omit it. A newly submitted query can return
404 before its log is recorded, so polling callers should retry that case.

Pass `live: true` when polling progress: the server then answers from running and recently
finished queries only and never searches the query history, so a query that has not started yet
returns 404 without using any compute.

```ruby
info = client.get_query("query-uuid")
puts info.client_interface # "HTTP", "ArrowFlightSQL", or "Postgres"
puts info.progress&.percentage # nil when no progress estimate is available

progress = client.get_query("query-uuid", live: true)
```

### `cancel_query`

Cancels a running query by ID. The optional `session_id:` keyword remains
available for older servers that require it.

```ruby
client.cancel_query("query-uuid")
```

### `validate`

Validates a SQL statement without executing it.

```ruby
resp = client.validate(statement: "SELECT * FROM invalid_table")
puts resp.valid # => false
puts resp.error
```

### `get_task`

Retrieves the status of an asynchronous append task.

```ruby
task = client.get_task("task-uuid")
puts task.status # "pending" or "completed"
```

### `explain`

Returns scan estimates for a SQL statement without executing it.

```ruby
resp = client.explain(
  statement: "SELECT * FROM users WHERE age > 25",
  include_plan: true
)

resp.tables.each do |table|
  puts "#{table.table_name}: ~#{table.estimated_rows} rows"
end
```

### `autocomplete`

Returns SQL autocomplete suggestions.

```ruby
resp = client.autocomplete(
  statement: "SEL",
  max_suggestions: 5
)

resp.suggestions.each do |suggestion|
  puts suggestion.suggestion
end
```

## Configuration

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `username` | String | `ENV["ALTERTABLE_USERNAME"]` | Basic Auth username |
| `password` | String | `ENV["ALTERTABLE_PASSWORD"]` | Basic Auth password |
| `basic_auth_token` | String | `ENV["ALTERTABLE_BASIC_AUTH_TOKEN"]` | Pre-encoded Basic Auth token |
| `base_url` | String | `https://api.altertable.ai` | API base URL |
| `timeout` | Integer | `10` | Request timeout in seconds |
| `open_timeout` | Integer | `5` | Connection timeout in seconds |
| `user_agent` | String | `nil` | Custom User-Agent suffix |

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
