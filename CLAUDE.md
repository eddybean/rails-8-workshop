# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Development
bin/dev                          # Web server + Tailwind CSS watch (use this, not bin/rails server alone)
bin/rails db:setup               # Create and seed the database

# Tests
bin/rails test                   # All unit/integration tests
bin/rails test:system            # System tests (Capybara + headless Chrome)
bin/rails test test/models/post_test.rb          # Single test file
bin/rails test test/models/post_test.rb:25       # Single test at line number

# CI (runs locally)
bin/ci                           # RuboCop + bundler-audit + importmap audit + brakeman + all tests

# Security scanning
bin/brakeman                     # Static analysis for Rails vulnerabilities
bin/bundler-audit                # Check gems for known CVEs

# Background jobs
bin/jobs                         # Start Solid Queue worker
```

## Architecture

Blog platform: authentication, posts with draft/publish workflow, comments, Pundit authorization, background jobs.

**Stack:** Rails 8.1.2 / Ruby 4.0.1 / SQLite3 / Hotwire (Turbo + Stimulus) / Tailwind CSS / Importmap (no Node build step) / Solid Stack (Queue, Cache, Cable — database-backed, no Redis)

### Layer Structure

```
app/
  controllers/          # Thin controllers — delegate to services
  services/             # One use case per class; return Result Struct
  queries/              # Complex ActiveRecord queries
  presenters/           # View logic (HTML formatting, labels)
  policies/             # Pundit authorization (deny by default)
  jobs/                 # Solid Queue jobs
  models/               # ActiveRecord + validations + scopes
  javascript/controllers/  # Stimulus controllers
```

### Key Patterns

**Current user context** — Use `Current.user` everywhere, never `current_user`. This is set by the `Authentication` concern via `ActiveSupport::CurrentAttributes`.

**Strong parameters** — Use `params.expect` (Rails 8):
```ruby
params.expect(post: [:title, :body])
```

**Service objects** return a Result Struct:
```ruby
Result = Struct.new(:success?, :post, :error, keyword_init: true)
```

**RESTful design** — No custom controller actions. Model non-CRUD operations as new resources:
- Publish/unpublish → `Posts::PublicationsController` (create/destroy)

**Pundit** — `pundit_user` is `Current.user`. Scope always filters by auth state (anonymous sees only published posts).

### Routes Overview

```
resource  :session, :registration, :passwords
resources :posts do
  resources :comments, only: [:create, :destroy]
  resource  :publication, only: [:create, :destroy], module: :posts
end
```

## Testing

**Framework:** Minitest + Fixtures. No FactoryBot.

**Fixtures** (`test/fixtures/`):
- `users.yml`: `alice` (admin), `bob` (member)
- `posts.yml`: `published_post`, `draft_post` (both alice's), `bobs_post`

**Auth helper:** `sign_in_as(user)` — defined in `test/test_helpers/session_test_helper.rb`

**Password requirement:** 12+ characters minimum. Use `"password123secure"` in tests.

**Policy tests** instantiate Pundit policies directly:
```ruby
PostPolicy.new(user, post).update?
```

## Workshop Phases (Git Tags)

```
workshop/00-start           # Empty Rails app
workshop/01-foundation      # Auth, models, CRUD (54 tests)
workshop/02-business-logic  # Services, Queries, Presenters (63 tests)
workshop/03-hotwire         # Turbo Drive/Frames/Streams, Stimulus (63 tests)
workshop/04-security        # Pundit authorization, rate limiting (78 tests)
workshop/05-infrastructure  # Solid Queue, Job Continuations (81 tests)
```

`main` branch has the fully implemented app.
