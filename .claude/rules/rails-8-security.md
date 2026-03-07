# Rails 8 Security Best Practices

## SQL Injection Prevention

Never interpolate user input into SQL strings. Always use parameterized queries:

```ruby
# NEVER — SQL injection vulnerability
User.where("name = '#{params[:name]}'")

# Positional placeholder
User.where("name = ? AND active = ?", params[:name], true)

# Named placeholder (preferred for readability)
User.where("name = :name AND role = :role", name: params[:name], role: "admin")

# ActiveRecord methods are safe by default
User.where(name: params[:name], active: true)
User.find_by(email: params[:email])
```

Be especially careful with `order` clauses — sanitize with an allowlist:

```ruby
ALLOWED_SORT_COLUMNS = %w[name created_at email].freeze

column = ALLOWED_SORT_COLUMNS.include?(params[:sort]) ? params[:sort] : "created_at"
User.order(column => :asc)
```

## XSS Prevention

Rails escapes ERB output by default. Never bypass this without explicit trust:

```erb
<!-- Safe: escaped automatically -->
<%= @user.bio %>

<!-- UNSAFE: bypasses escaping — only use for trusted HTML -->
<%= raw @user.bio %>
<%= @user.bio.html_safe %>

<!-- Safe alternative for trusted Markdown rendering -->
<%= render_markdown(@post.body) %>
```

Apply Content-Security-Policy in production:

```ruby
# config/initializers/content_security_policy.rb
Rails.application.config.content_security_policy do |policy|
  policy.default_src :self
  policy.script_src :self
  policy.style_src :self, :unsafe_inline  # tighten when possible
  policy.img_src :self, :data, "https://cdn.example.com"
  policy.connect_src :self
  policy.font_src :self
end
```

## CSRF Protection

Rails enables CSRF protection by default. Never disable it globally:

```ruby
# ApplicationController — this should always be present
class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
end

# API-only controllers that use token auth may skip it:
class Api::BaseController < ActionController::API
  # ActionController::API does not include CSRF by default
end
```

All `form_with` and `form_for` helpers inject the CSRF token automatically. When using `fetch`/XHR, include the token:

```javascript
const token = document.querySelector("meta[name=csrf-token]").content
fetch("/api/resource", {
  method: "POST",
  headers: { "X-CSRF-Token": token, "Content-Type": "application/json" },
  body: JSON.stringify(data)
})
```

## Rate Limiting (Rails 8 Built-in)

Use the built-in `rate_limit` controller macro:

```ruby
class SessionsController < ApplicationController
  rate_limit to: 5, within: 1.minute, only: [:create], by: -> { request.remote_ip }
end

class PasswordResetsController < ApplicationController
  rate_limit to: 3, within: 15.minutes, only: [:create]
end
```

## Authentication

Use the Rails 8 authentication generator:

```bash
rails generate authentication
```

When implementing authentication manually, follow these rules:

```ruby
class SessionsController < ApplicationController
  def create
    user = User.authenticate_by(email: params[:email], password: params[:password])

    if user
      reset_session                          # Prevent session fixation
      session[:user_id] = user.id
      redirect_to root_path
    else
      flash.now[:alert] = "Invalid credentials"
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session                            # Invalidate all session data
    redirect_to login_path
  end
end
```

Password rules:
- Use `has_secure_password` (bcrypt, minimum cost 12 in production)
- Password reset tokens must be time-limited (expire in ≤1 hour)
- Use `SecureRandom.urlsafe_base64` for tokens, never sequential IDs

## Authorization

Use Pundit for resource-level authorization:

```ruby
# app/policies/post_policy.rb
class PostPolicy < ApplicationPolicy
  def update?
    user.admin? || record.author == user
  end

  def destroy?
    user.admin?
  end
end

# Controller
class PostsController < ApplicationController
  def update
    @post = Post.find(params[:id])
    authorize @post                          # raises Pundit::NotAuthorizedError if denied
    @post.update!(post_params)
  end
end

# ApplicationController
class ApplicationController < ActionController::Base
  include Pundit::Authorization
  after_action :verify_authorized, except: :index
  after_action :verify_policy_scoped, only: :index
end
```

## Secrets and Credentials

Never store secrets in environment variables checked into source control or in plain `.env` files. Use Rails encrypted credentials:

```bash
rails credentials:edit                       # Opens encrypted credentials
rails credentials:edit --environment production
```

Access in code:

```ruby
Rails.application.credentials.stripe[:secret_key]
Rails.application.credentials.dig(:stripe, :secret_key)
```

For Kamal deployments, use `rails credentials:fetch`:

```bash
STRIPE_SECRET=$(rails credentials:fetch stripe.secret_key)
```

## Strong Parameters

Use `params.expect` (Rails 8) to fail fast on unexpected types:

```ruby
# Scalar fields
user_params = params.expect(user: [:email, :name, :password])

# Arrays
tag_params = params.expect(post: [:title, { tag_ids: [] }])

# Nested hashes
profile_params = params.expect(user: [:email, { profile: [:bio, :avatar] }])
```

## Security Scanning Tools

Run these regularly in CI:

```bash
# Static analysis for Rails security issues
bundle exec brakeman --no-pager

# Dependency vulnerability check
bundle exec bundler-audit check --update
```

Add to `Gemfile`:

```ruby
gem "brakeman", require: false, group: :development
gem "bundler-audit", require: false, group: :development
```

## HTTP Security Headers (Rails 8 Defaults)

Rails sets these automatically — do not override without reason:

```
X-Frame-Options: SAMEORIGIN
X-Content-Type-Options: nosniff
X-XSS-Protection: 0            (modern browsers rely on CSP instead)
Referrer-Policy: strict-origin-when-cross-origin
```

Add `Strict-Transport-Security` in production config:

```ruby
# config/environments/production.rb
config.force_ssl = true  # Sets HSTS header automatically
```
