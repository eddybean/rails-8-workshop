# Rails 8 Conventions and Architecture Patterns

## Naming Conventions

- **Files**: snake_case (`user_registration_service.rb`)
- **Classes/Modules**: PascalCase (`UserRegistrationService`)
- **Methods/Variables**: snake_case (`find_by_email`)
- **Constants**: SCREAMING_SNAKE_CASE (`MAX_RETRY_COUNT`)
- **Database tables**: plural snake_case (`user_sessions`)
- **Models**: singular (`User`, `UserSession`)
- **Controllers**: plural (`UsersController`, `UserSessionsController`)

## RESTful Design

Controllers expose only the 7 standard actions: `index`, `show`, `new`, `create`, `edit`, `update`, `destroy`.

If you need non-RESTful actions, create a new resource instead:

```ruby
# Bad: non-RESTful custom action
resources :posts do
  post :publish
end

# Good: new resource
resources :post_publications, only: [:create, :destroy]
```

## Thin Controllers

Controllers must not contain business logic. Delegate to service objects:

```ruby
class UsersController < ApplicationController
  def create
    result = UserRegistrationService.call(user_params)

    if result.success?
      redirect_to result.user, notice: "Welcome!"
    else
      @user = result.user
      render :new, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.expect(user: [:email, :password, :name])
  end
end
```

## Strong Parameters: params.expect (Rails 8+)

Use `params.expect` instead of `params.require.permit`. It provides type checking and fails fast:

```ruby
# Rails 8 recommended
user_params = params.expect(user: [:email, :password, :name])

# Nested parameters
post_params = params.expect(post: [:title, :body, { tags: [] }])

# Legacy (Rails 7 compatible, still valid)
user_params = params.require(:user).permit(:email, :password, :name)
```

## Service Layer (app/services/)

One service = one use case. Return a result object, not boolean:

```ruby
# app/services/user_registration_service.rb
class UserRegistrationService
  Result = Struct.new(:success?, :user, :errors, keyword_init: true)

  def self.call(params)
    new(params).call
  end

  def initialize(params)
    @params = params
  end

  def call
    user = User.new(@params)

    if user.save
      UserMailer.welcome(user).deliver_later
      Result.new(success?: true, user: user, errors: [])
    else
      Result.new(success?: false, user: user, errors: user.errors)
    end
  end
end
```

## Query Objects (app/queries/)

Extract complex ActiveRecord queries into dedicated classes:

```ruby
# app/queries/active_users_query.rb
class ActiveUsersQuery
  def initialize(relation = User.all)
    @relation = relation
  end

  def call(since: 30.days.ago, limit: 50)
    @relation
      .where("last_active_at >= ?", since)
      .where(banned: false)
      .order(last_active_at: :desc)
      .limit(limit)
  end
end

# Usage
ActiveUsersQuery.new.call(since: 7.days.ago)
ActiveUsersQuery.new(current_user.team.users).call
```

## Presenter / View Object (app/presenters/)

Keep view logic out of models and templates:

```ruby
# app/presenters/user_presenter.rb
class UserPresenter
  def initialize(user, view_context)
    @user = user
    @h = view_context
  end

  def display_name
    @user.full_name.presence || @user.email
  end

  def membership_badge
    @h.content_tag(:span, @user.plan.upcase, class: "badge badge-#{@user.plan}")
  end

  def joined_at
    @h.time_tag(@user.created_at, @user.created_at.strftime("%B %Y"))
  end
end
```

## Controller Concerns (app/controllers/concerns/)

Extract cross-cutting controller behavior:

```ruby
# app/controllers/concerns/rate_limitable.rb
module RateLimitable
  extend ActiveSupport::Concern

  included do
    rate_limit to: 10, within: 1.minute, only: :create
  end
end

class SessionsController < ApplicationController
  include RateLimitable
end
```

## Authentication (Rails 8 Generator)

Use the built-in authentication generator for new projects:

```bash
rails generate authentication
```

This creates `User`, `Session`, `Password` models with bcrypt, plus controllers and views. Do not roll custom authentication from scratch.

## Directory Structure for Additional Layers

```
app/
  services/        # Business use cases (one class per use case)
  queries/         # Complex ActiveRecord queries
  presenters/      # View logic
  forms/           # Multi-model form objects
  policies/        # Authorization (Pundit)
  jobs/            # Active Job subclasses
  mailers/
  models/
  controllers/
  views/
```
