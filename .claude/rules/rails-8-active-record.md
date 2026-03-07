# Rails 8 Active Record Best Practices

## N+1 Query Prevention

Always eager-load associations that are accessed in loops. Use the right method:

| Method | When to use |
|---|---|
| `includes` | Default — Rails picks JOIN or separate queries automatically |
| `preload` | Force separate queries (when JOIN breaks pagination) |
| `eager_load` | Force LEFT OUTER JOIN (when WHERE on association columns) |

```ruby
# Bad: N+1
posts = Post.all
posts.each { |p| puts p.author.name }   # 1 + N queries

# Good
posts = Post.includes(:author).all
posts.each { |p| puts p.author.name }   # 2 queries

# When filtering on association columns, use eager_load
Post.eager_load(:comments).where(comments: { approved: true })

# Nested associations
Post.includes(comments: :author).all
```

Add Bullet gem in development to detect N+1 automatically:

```ruby
# Gemfile
gem "bullet", group: :development

# config/environments/development.rb
config.after_initialize do
  Bullet.enable = true
  Bullet.rails_logger = true
  Bullet.add_footer = true
end
```

## Scopes

Rules for scopes:
- Use a lambda always (avoids evaluation at class load time)
- One scope = one filter concern
- If scope body exceeds one line, promote to a class method

```ruby
class Post < ApplicationRecord
  # Good: simple, single-concern lambda scopes
  scope :published, -> { where(published: true) }
  scope :recent, -> { order(created_at: :desc) }
  scope :by_author, ->(author) { where(author: author) }

  # Complex logic: use class method instead
  def self.trending(since: 7.days.ago, min_views: 100)
    published
      .where("published_at >= ?", since)
      .where("view_count >= ?", min_views)
      .order(view_count: :desc)
  end
end
```

Do not chain scopes in models that encode business rules. Put that in a Query Object.

## Validations

Apply in this order: built-in validators → custom validators → database constraints.

```ruby
class User < ApplicationRecord
  # 1. Built-in validators
  validates :email, presence: true,
                    uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true, length: { minimum: 2, maximum: 100 }
  validates :age, numericality: { greater_than_or_equal_to: 18 }, allow_nil: true
  validates :role, inclusion: { in: %w[admin member guest] }

  # 2. Custom validators (reusable — separate class)
  validates_with StrongPasswordValidator, on: :create

  # 3. Custom validate method (one-off)
  validate :email_not_in_blocklist

  private

  def email_not_in_blocklist
    errors.add(:email, "is not allowed") if EmailBlocklist.include?(email)
  end
end
```

Always back uniqueness validations with a database unique index:

```ruby
# migration
add_index :users, :email, unique: true
```

## Migrations

Every migration must specify `null:`, `default:`, and indexes explicitly:

```ruby
def change
  create_table :orders do |t|
    t.references :user, null: false, foreign_key: true
    t.string :status, null: false, default: "pending"
    t.decimal :total_cents, null: false, precision: 10, scale: 2, default: 0
    t.text :notes
    t.timestamps null: false
  end

  add_index :orders, :status
  add_index :orders, [:user_id, :created_at]
end
```

- Never use `change_column` in a reversible migration — use `up`/`down` or `safety_assured` (strong_migrations)
- Add indexes for every foreign key and any column used in `WHERE`, `ORDER BY`, or `GROUP BY`

## Select Only Needed Columns

```ruby
# Bad: loads all columns
User.where(active: true).each { |u| puts u.name }

# Good
User.select(:id, :name, :email).where(active: true)

# For aggregates
User.where(active: true).count
User.group(:role).count
```

## Batch Processing

Never load a large table into memory. Use `find_each` or `in_batches`:

```ruby
# Iterate records one-by-one (default batch: 1000)
User.find_each(batch_size: 500) do |user|
  UserSyncJob.perform_later(user.id)
end

# Operate on batches as relations
Order.where(status: "pending").in_batches do |batch|
  batch.update_all(notified_at: Time.current)
end
```

## Transactional Job Enqueue (Rails 8+)

Enqueue jobs after the transaction commits to prevent jobs running before DB changes are visible:

```ruby
class Order < ApplicationRecord
  after_create_commit -> { OrderConfirmationJob.perform_later(self) }
  # after_create_commit uses enqueue_after_transaction_commit automatically in Rails 8
end

# Or explicitly in service objects
ActiveRecord::Base.transaction do
  order = Order.create!(order_params)
  order.line_items.create!(items_params)
  # Job is enqueued after transaction commits, not inside it
  OrderConfirmationJob.set(wait: nil).perform_later(order.id)
end
```

## Deprecated Associations (Rails 8.1+)

Use `deprecated_belongs_to` to signal associations slated for removal:

```ruby
class Post < ApplicationRecord
  deprecated_belongs_to :legacy_category, mode: :warn  # logs warning
  # mode: :raise  — raises ActiveRecord::DeprecatedAssociationError
  # mode: :notify — triggers ActiveSupport notification
end
```

## General Query Rules

- Use `find` (raises) when record must exist; `find_by` (returns nil) when optional
- Prefer `where.not` over negative SQL strings
- Use `exists?` instead of `count > 0` or `present?` for existence checks
- Use `pluck` to extract single columns without instantiating models

```ruby
# Existence check
User.where(role: :admin).exists?          # SELECT 1 ...

# Single column extraction
User.active.pluck(:email)                 # Array of strings, no AR objects
User.active.pluck(:id, :email)            # Array of [id, email] pairs
```
