# Phase 2: Business Logic - Service Layer・Query Objects・Presenter

## 学習目標

- Fat Controller / Fat Model を避けるためにサービス層を設計できる
- Service Object で「1ユースケース = 1クラス」のパターンを実装できる
- Query Object で複雑なクエリをモデルから分離できる
- Presenter でビューの表示ロジックをテンプレートから分離できる
- `Result` オブジェクトパターンで成功/失敗を型安全に扱える

---

## なぜビジネスロジックを分離するのか

Rails 初心者が陥りやすいアンチパターン:

```ruby
# ❌ Fat Controller: ビジネスロジックがコントローラーに詰まっている
def create
  @post = Post.find(params[:post_id])
  return redirect_to @post, alert: "自分の投稿のみ公開できます" unless @post.author == current_user
  return redirect_to @post, alert: "すでに公開されています" if @post.published?

  if @post.update(published_at: Time.current)
    PostPublishedNotificationJob.perform_later(@post.id)
    UserMailer.notify_followers(@post).deliver_later
    # ... 複雑な処理 ...
    redirect_to @post, notice: "公開しました"
  else
    redirect_to @post, alert: "エラーが発生しました"
  end
end
```

**問題点**:
1. テストしにくい (HTTP レイヤーを介してしかテストできない)
2. ロジックを再利用できない (API エンドポイントから呼べない)
3. コントローラーが肥大化し、読みにくい

---

## 1. Service Objects (app/services/)

### 設計原則

- **1サービス = 1ユースケース**
- `self.call(...)` で呼び出す
- 戻り値は `Result` オブジェクト（boolean ではない）

### 実装例: PublishPostService

```ruby
class PublishPostService
  Result = Struct.new(:success?, :post, :error, keyword_init: true)

  def self.call(post, user)
    new(post, user).call
  end

  def initialize(post, user)
    @post = post
    @user = user
  end

  def call
    return failure("自分の投稿のみ公開できます") unless @post.author == @user
    return failure("すでに公開されています") if @post.published?

    if @post.update(published_at: Time.current)
      PostPublishedNotificationJob.perform_later(@post.id)
      Result.new(success?: true, post: @post, error: nil)
    else
      failure(@post.errors.full_messages.to_sentence)
    end
  end

  private

  def failure(message)
    Result.new(success?: false, post: @post, error: message)
  end
end
```

### コントローラーがスリムになる

```ruby
# ✅ Fat Controller → Thin Controller
def create
  result = PublishPostService.call(@post, Current.user)

  if result.success?
    redirect_to @post, notice: "投稿を公開しました"
  else
    redirect_to @post, alert: result.error
  end
end
```

### テスト: HTTP を介さずに単体テストできる

```ruby
class PublishPostServiceTest < ActiveSupport::TestCase
  test "自分の投稿を公開できる" do
    post = posts(:draft_post)
    result = PublishPostService.call(post, post.author)

    assert result.success?
    assert post.reload.published?
  end

  test "他人の投稿は公開できない" do
    post = posts(:draft_post)
    other_user = users(:bob)
    result = PublishPostService.call(post, other_user)

    assert_not result.success?
    assert_equal "自分の投稿のみ公開できます", result.error
  end
end
```

---

## 2. Query Objects (app/queries/)

### なぜモデルのスコープだけでは不十分か

```ruby
# ❌ モデルに複雑なクエリが増えていく
class Post < ApplicationRecord
  scope :published_with_author_for_homepage, -> { ... }
  scope :draft_for_user_sorted_by_updated, ->(user) { ... }
  # モデルがクエリ定義だらけになる
end
```

### Query Object パターン

```ruby
class PostsQuery
  def initialize(relation = Post.all)
    @relation = relation
  end

  # 公開済み投稿を最新順で返す（N+1 防止の includes 付き）
  def published(limit: 20)
    @relation
      .published
      .includes(:author)
      .recent
      .limit(limit)
  end

  # ユーザーの下書き投稿を返す
  def drafts_for(user)
    @relation
      .draft
      .by_author(user)
      .recent
  end
end
```

**関係**の注入でテストが容易になる:

```ruby
# 本番: 全投稿から検索
PostsQuery.new.published

# テスト: 特定のサブセットで検索
PostsQuery.new(user.posts).published

# ユーザーの投稿だけ対象にする
PostsQuery.new(user.posts).drafts_for(user)
```

---

## 3. Presenter (app/presenters/)

### ビューに混ざるロジックを取り出す

```erb
<%# ❌ ビューにロジックが混在している %>
<% if @post.published_at %>
  <span class="px-2 py-1 text-xs bg-green-100 text-green-800 rounded-full">公開中</span>
  <time><%= @post.published_at.strftime('%Y年%m月%d日') %> 公開</time>
<% else %>
  <span class="px-2 py-1 text-xs bg-yellow-100 text-yellow-800 rounded-full">下書き</span>
  <span>未公開</span>
<% end %>
```

### Presenter で表示ロジックを集約

```ruby
class PostPresenter
  def initialize(post, view_context)
    @post = post
    @h = view_context
  end

  def status_badge
    if @post.published?
      @h.content_tag(:span, "公開中",
        class: "px-2 py-1 text-xs font-medium bg-green-100 text-green-800 rounded-full")
    else
      @h.content_tag(:span, "下書き",
        class: "px-2 py-1 text-xs font-medium bg-yellow-100 text-yellow-800 rounded-full")
    end
  end

  def published_at_label
    if @post.published?
      "#{@h.time_tag(@post.published_at, @post.published_at.strftime('%Y年%m月%d日'))} 公開"
    else
      "未公開"
    end
  end

  # 投稿者名（name がなければ email の @ より前を使う）
  def author_display_name
    @post.author.name.presence || @post.author.email_address.split("@").first
  end
end
```

### ビューでの使い方

```erb
<%# コントローラーで: @presenter = PostPresenter.new(@post, view_context) %>
<%= @presenter.status_badge %>
<%= @presenter.published_at_label %>
```

---

## 4. RESTful 設計の応用: PostPublicationsController

「投稿を公開する」という操作を Rails の RESTful 設計で表現する方法:

```ruby
# ❌ 非 RESTful: カスタムアクションを追加
resources :posts do
  post :publish    # POST /posts/:id/publish
  post :unpublish  # POST /posts/:id/unpublish
end

# ✅ RESTful: 「公開状態」を新しいリソースとして表現
resources :posts do
  resource :publication, only: [:create, :destroy], module: :posts
  # POST   /posts/:post_id/publication → create  (公開する)
  # DELETE /posts/:post_id/publication → destroy (下書きに戻す)
end
```

**考え方**: 「公開する」= `publication` というリソースを **作成** する
「下書きに戻す」= `publication` というリソースを **削除** する

```ruby
module Posts
  class PublicationsController < ApplicationController
    def create
      result = PublishPostService.call(@post, Current.user)
      result.success? ? redirect_to(@post, notice: "公開しました") :
                        redirect_to(@post, alert: result.error)
    end

    def destroy
      @post.update!(published_at: nil)
      redirect_to @post, notice: "下書きに戻しました", status: :see_other
    end
  end
end
```

---

## 演習問題

### 基本
1. `UnpublishPostService` を作成してください。`PostPublicationsController#destroy` の処理をサービスに移してください

### 応用
2. `PostsQuery` に `search(keyword)` メソッドを追加してください。投稿のタイトルと本文を LIKE 検索します

### チャレンジ
3. `UserPresenter` を作成し、ユーザーのプロフィール表示（投稿数、加入日など）を担当させてください
