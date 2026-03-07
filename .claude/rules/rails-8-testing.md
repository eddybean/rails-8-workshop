# Rails 8 Testing Strategy

## Test Framework: Minitest (Rails Default)

Use Minitest with fixtures. It is faster than RSpec, ships with Rails, and integrates natively with the test harness.

Use RSpec only when the team has a strong existing convention. Do not mix frameworks in one project.

## Test Pyramid

| Layer | Tool | Target coverage |
|---|---|---|
| Unit (models, services, queries) | Minitest | ~70% |
| Integration (controllers, routes) | ActionDispatch::IntegrationTest | ~20% |
| System (browser, end-to-end) | ActionDispatch::SystemTestCase | ~10% |

## Unit Tests

Test one behavior per test method. Use descriptive method names:

```ruby
# test/models/user_test.rb
class UserTest < ActiveSupport::TestCase
  test "is valid with email and password" do
    user = User.new(email: "user@example.com", password: "s3curePass!")
    assert user.valid?
  end

  test "is invalid without email" do
    user = User.new(password: "s3curePass!")
    assert_not user.valid?
    assert_includes user.errors[:email], "can't be blank"
  end

  test "email must be unique" do
    existing = users(:alice)
    duplicate = User.new(email: existing.email, password: "s3curePass!")
    assert_not duplicate.valid?
  end
end
```

Test service objects in isolation:

```ruby
# test/services/user_registration_service_test.rb
class UserRegistrationServiceTest < ActiveSupport::TestCase
  test "returns success with valid params" do
    result = UserRegistrationService.call(email: "new@example.com", password: "s3curePass!")
    assert result.success?
    assert result.user.persisted?
  end

  test "returns failure with invalid params" do
    result = UserRegistrationService.call(email: "", password: "")
    assert_not result.success?
    assert_not_empty result.errors
  end
end
```

## Fixtures

Use fixtures for baseline data. Keep fixtures minimal and semantically named:

```yaml
# test/fixtures/users.yml
alice:
  email: alice@example.com
  password_digest: <%= BCrypt::Password.create("password") %>
  role: admin
  created_at: <%= 1.month.ago %>

bob:
  email: bob@example.com
  password_digest: <%= BCrypt::Password.create("password") %>
  role: member
  created_at: <%= 1.week.ago %>
```

Reference fixtures by label in tests:

```ruby
user = users(:alice)
assert user.admin?
```

Do not use FactoryBot unless the project already depends on it and the team has agreed.

## Integration Tests

Test controller behavior including authentication, redirects, and response codes:

```ruby
# test/controllers/posts_controller_test.rb
class PostsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:alice)
    @post = posts(:draft)
  end

  test "GET /posts returns 200" do
    get posts_url
    assert_response :success
  end

  test "POST /posts creates a post when authenticated" do
    sign_in @user
    assert_difference("Post.count") do
      post posts_url, params: { post: { title: "Hello", body: "World" } }
    end
    assert_redirected_to post_url(Post.last)
  end

  test "POST /posts requires authentication" do
    post posts_url, params: { post: { title: "Hello", body: "World" } }
    assert_redirected_to login_url
  end
end
```

## System Tests

Test complete user flows in a real browser (Capybara + Selenium):

```ruby
# test/system/posts_test.rb
class PostsTest < ApplicationSystemTestCase
  driven_by :selenium, using: :headless_chrome

  setup { @user = users(:alice) }

  test "user can create a post" do
    sign_in_as @user
    visit new_post_url

    fill_in "Title", with: "My First Post"
    fill_in "Body", with: "Some content here"
    click_on "Publish"

    assert_text "My First Post"
    assert_current_path post_path(Post.last)
  end
end
```

Limit system tests to critical happy paths only. They are slow and should not replace unit tests.

## Mailer and Job Tests

```ruby
# Mailer: assert no real delivery in test mode
class UserMailerTest < ActionMailer::TestCase
  test "welcome email" do
    mail = UserMailer.welcome(users(:bob))
    assert_equal "Welcome!", mail.subject
    assert_equal ["bob@example.com"], mail.to
  end
end

# Jobs: assert enqueue without performing
class PostsControllerTest < ActionDispatch::IntegrationTest
  test "enqueues notification job on publish" do
    assert_enqueued_with(job: PostPublishedNotificationJob) do
      sign_in users(:alice)
      post publish_post_url(posts(:draft))
    end
  end
end
```

## Parallel Tests (Rails 8)

Enable parallel test execution in `test_helper.rb`:

```ruby
class ActiveSupport::TestCase
  parallelize(workers: :number_of_processors)
  parallelize_setup { |worker| ActiveRecord::Base.establish_connection }
end
```

## Local CI (Rails 8.1)

Define CI checks in `config/ci.rb` and run with `bin/ci`:

```ruby
# config/ci.rb
Rails.application.configure do
  config.ci.run "bundle exec brakeman --no-pager"
  config.ci.run "bundle exec bundler-audit check --update"
  config.ci.run "bin/rails test"
  config.ci.run "bin/rails test:system"
end
```

```bash
bin/ci   # Run full CI suite locally
```

## Key Assertions

```ruby
assert expression                   # truthy
assert_not expression               # falsy
assert_equal expected, actual
assert_includes collection, item
assert_difference "Model.count", 1  # block increases count by 1
assert_no_difference "Model.count"  # block leaves count unchanged
assert_response :success            # 2xx
assert_response :redirect           # 3xx
assert_redirected_to path           # specific redirect target
assert_enqueued_with job: MyJob
assert_performed_with job: MyJob
assert_emails 1                     # ActionMailer delivery count
assert_text "content"               # Capybara system tests
```

## What NOT to Test

- Rails internals (validations provided by the framework)
- Trivial delegations with no logic
- Private methods directly — test through the public interface
