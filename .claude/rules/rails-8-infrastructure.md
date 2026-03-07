# Rails 8 Infrastructure: Solid Stack, Kamal 2, Deployment

## Solid Queue (Default Background Job Backend)

Rails 8 uses Solid Queue by default — no Redis required. It is database-backed and production-ready.

Configuration (`config/queue.yml`):

```yaml
default: &default
  dispatchers:
    - polling_interval: 1
      batch_size: 500
  workers:
    - queues: [default, mailers]   # Always list queues explicitly — avoid wildcard "*"
      threads: 5
      processes: 1
      polling_interval: 0.1
    - queues: [critical]
      threads: 3
      processes: 1
      polling_interval: 0.05

production:
  <<: *default
```

> **Warning**: Do not use `queues: "*"` in Solid Queue — it degrades performance on both SQLite and PostgreSQL.

Define Active Jobs with appropriate queue and retry policy:

```ruby
class SendEmailJob < ApplicationJob
  queue_as :mailers
  retry_on Net::TimeoutError, wait: :polynomially_longer, attempts: 5
  discard_on ActiveJob::DeserializationError

  def perform(user_id)
    user = User.find(user_id)
    UserMailer.welcome(user).deliver_now
  end
end
```

## Active Job Continuations (Rails 8.1)

Long-running jobs can checkpoint progress and resume after a server restart. Use this for jobs that exceed deployment shutdown windows (Kamal default: 30 seconds):

```ruby
class DataImportJob < ApplicationJob
  include ActiveJob::Continuations   # Rails 8.1+

  def perform(import_id)
    import = DataImport.find(import_id)

    import.pending_rows.find_each do |row|
      process_row(row)
      checkpoint! if row.id % 100 == 0   # Save progress every 100 rows
    end
  end
end
```

`checkpoint!` serializes current state and re-enqueues the job from where it stopped.

## Solid Cache (Database-Backed Cache)

Solid Cache stores cache entries in the database using a FIFO eviction strategy. It replaces Redis for caching use cases.

```ruby
# config/environments/production.rb
config.cache_store = :solid_cache_store

# config/cache.yml
default: &default
  database: cache
  store_options:
    max_size: <%= 10.gigabytes %>
    max_age: <%= 30.days.to_i %>

production:
  <<: *default
```

Use Rails caching as normal:

```ruby
Rails.cache.fetch("user/#{user.id}/stats", expires_in: 1.hour) do
  compute_expensive_stats(user)
end

# Fragment caching in views
<% cache @post do %>
  <%= render @post %>
<% end %>
```

Solid Cache FIFO eviction: entries are expired in write order when `max_size` or `max_age` is reached. This is not LRU — hot entries can be evicted. Size limits accordingly.

## Solid Cable (WebSocket Adapter)

Solid Cable backs ActionCable with the database instead of Redis. Suitable for apps with moderate WebSocket load:

```yaml
# config/cable.yml
production:
  adapter: solid_cable
  polling_interval: 100ms       # Default — messages delivered within 100ms
  message_retention: <%= 1.day.to_i %>
```

Use ActionCable channels as normal:

```ruby
class NotificationsChannel < ApplicationCable::Channel
  def subscribed
    stream_for current_user
  end
end

# Broadcast from anywhere
NotificationsChannel.broadcast_to(user, { type: "alert", body: "New message" })
```

Switch to a dedicated Redis-backed adapter for apps with high WebSocket volume (thousands of concurrent connections with frequent messages).

## Kamal 2 Deployment

Kamal 2 deploys Dockerized Rails apps with zero-downtime Blue/Green strategy and built-in Let's Encrypt SSL.

Minimum `config/deploy.yml`:

```yaml
service: myapp
image: registry.example.com/myapp

servers:
  web:
    - 192.168.1.10
  job:
    hosts:
      - 192.168.1.10
    cmd: bundle exec rake solid_queue:start

proxy:
  ssl: true
  host: myapp.example.com

registry:
  server: registry.example.com
  username: deploy
  password:
    - KAMAL_REGISTRY_PASSWORD

env:
  secret:
    - RAILS_MASTER_KEY
  clear:
    RAILS_ENV: production
    DB_HOST: db.example.com

accessories:
  db:
    image: postgres:16
    host: 192.168.1.10
    env:
      secret:
        - POSTGRES_PASSWORD
    directories:
      - data:/var/lib/postgresql/data
```

Core Kamal commands:

```bash
kamal setup              # First-time server provisioning
kamal deploy             # Deploy new version (zero-downtime)
kamal rollback           # Roll back to previous version
kamal logs               # Tail application logs
kamal app exec --reuse 'bin/rails console'   # Rails console on server
kamal secrets fetch      # Fetch secrets from Rails credentials
```

Fetch secrets from Rails credentials for Kamal:

```bash
# Avoids plaintext secrets in shell history
export KAMAL_REGISTRY_PASSWORD=$(rails credentials:fetch kamal.registry_password)
```

## Thruster (HTTP Proxy)

Thruster runs in front of Puma and provides:
- X-Sendfile / X-Accel-Redirect for file streaming
- Gzip/Brotli asset compression
- HTTP cache headers for static assets
- HTTP/2 push (via Kamal Proxy)

Thruster is zero-configuration — it activates automatically when the `THRUSTER_*` environment variables or Kamal Proxy headers are present. No code changes required.

For file downloads, use `send_file` and Thruster handles the X-Sendfile acceleration:

```ruby
def download
  send_file @attachment.path,
    filename: @attachment.filename,
    type: @attachment.content_type,
    disposition: "attachment"
end
```

## Production Configuration Checklist

```ruby
# config/environments/production.rb
config.force_ssl = true                    # HTTPS only
config.log_level = :info                   # Reduce log noise
config.cache_classes = true                # Frozen class loading
config.eager_load = true                   # Load all code at boot
config.assets.compile = false              # Pre-compiled only
config.log_tags = [:request_id]            # Trace requests in logs
config.action_mailer.delivery_method = :smtp
config.active_job.queue_adapter = :solid_queue
config.cache_store = :solid_cache_store
```

## Database Configuration for Solid Stack

Rails 8 uses a multi-database setup by default — one database per Solid component:

```yaml
# config/database.yml
production:
  primary:
    database: myapp_production
    adapter: postgresql
  cache:
    database: myapp_cache_production
    adapter: postgresql
    migrations_paths: db/cache_migrate
  queue:
    database: myapp_queue_production
    adapter: postgresql
    migrations_paths: db/queue_migrate
  cable:
    database: myapp_cable_production
    adapter: postgresql
    migrations_paths: db/cable_migrate
```

Run migrations for all databases:

```bash
bin/rails db:migrate          # Primary only
bin/rails db:migrate:all      # All configured databases
```
