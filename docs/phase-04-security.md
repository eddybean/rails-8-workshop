# Phase 4: Security - Pundit 認可・Rate Limiting・CSP

## 学習目標

- 認証（Authentication）と認可（Authorization）の違いを理解する
- Pundit でリソースレベルの認可を実装できる
- `Policy` と `Scope` の使い分けができる
- Rails 8 組み込みの `rate_limit` でブルートフォース攻撃を防御できる
- Content Security Policy (CSP) でXSS攻撃のリスクを軽減できる

---

## 認証と認可の違い

| 概念 | 意味 | 例 |
|---|---|---|
| **認証** (Authentication) | 「あなたは誰か」を確認する | ログイン/ログアウト |
| **認可** (Authorization) | 「あなたは何をしていいか」を制御する | 自分の投稿のみ編集できる |

Rails 8 組み込みの認証は Phase 1 で実装済みです。このフェーズでは **認可** を Pundit で実装します。

**Spring との比較**: Spring Security は認証と認可を同じフレームワークで扱いますが、Rails では認証（`rails generate authentication`）と認可（Pundit）を分けて使います。

---

## 1. Pundit の設計思想

Pundit は「Policy オブジェクト」でリソースごとの認可ルールを定義します。

```
リクエスト → コントローラー → authorize(@post) → PostPolicy#update? → true/false
```

**利点**:
- 認可ルールがモデルやコントローラーに散らばらない
- ポリシーは通常の Ruby クラスなので単体テストが容易
- `policy_scope` でクエリレベルの認可も実現できる

---

## 2. ApplicationController への組み込み

```ruby
class ApplicationController < ActionController::Base
  include Pundit::Authorization

  # Pundit に現在のユーザーを渡す
  # Current.user を使用 (current_user ではない)
  def pundit_user
    Current.user
  end

  # 認可エラーを一括ハンドリング
  rescue_from Pundit::NotAuthorizedError, with: :handle_not_authorized

  private

  def handle_not_authorized
    redirect_to root_url, alert: "この操作は許可されていません"
  end
end
```

---

## 3. Policy クラスの実装

### app/policies/application_policy.rb (Pundit が生成)

```ruby
class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  # デフォルトはすべて拒否
  def index? = false
  def show?  = false
  def create? = false
  def new?   = create?
  def update? = false
  def edit?  = update?
  def destroy? = false

  class Scope
    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    alias_method :scope, :scope  # @scope へのアクセサ

    def resolve
      raise NotImplementedError
    end
  end
end
```

### app/policies/post_policy.rb

```ruby
class PostPolicy < ApplicationPolicy
  def index? = true              # 誰でも一覧を見られる
  def show?  = true              # 誰でも詳細を見られる
  def create? = user.present?   # ログイン済みのみ作成可
  def new?    = create?

  def edit?   = owner?           # 投稿者のみ編集可
  def update? = owner?
  def destroy? = owner?          # 投稿者のみ削除可

  # Scope: クエリレベルの認可 (index で使用)
  class Scope < ApplicationPolicy::Scope
    def resolve
      if user
        scope.all        # ログイン済みは全投稿（下書き含む）
      else
        scope.published  # 未ログインは公開済みのみ
      end
    end
  end

  private

  def owner?
    user.present? && record.author == user
  end
end
```

### コントローラーでの使用

```ruby
class PostsController < ApplicationController
  def index
    # policy_scope: Scope#resolve を通してクエリを絞り込む
    @posts = policy_scope(Post)
  end

  def update
    @post = Post.find(params[:id])
    authorize @post  # PostPolicy#update? を呼ぶ → false なら NotAuthorizedError
    @post.update!(post_params)
  end
end
```

---

## 4. Scope: クエリレベルの認可

`authorize` は「この操作を許可するか」を1レコードに対して確認します。
`policy_scope` は「このクエリの結果として見せてよいレコード」を絞り込みます。

```ruby
# ログインしていない場合 → published のみ
# ログインしている場合  → 全投稿 (下書き含む)
@posts = policy_scope(Post)
```

**Django との比較**: Django の `QuerySet` に対して permission チェックを手動で書くのに相当しますが、Pundit はこれを `Scope` クラスとして体系的に管理します。

---

## 5. Rate Limiting (Rails 8 組み込み)

Rails 8 では外部 Gem なしでレート制限を実装できます。

```ruby
class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]

  # 3分間に10回以上ログインを試みると制限される (IP アドレス単位)
  rate_limit to: 10, within: 3.minutes, only: :create,
             by: -> { request.remote_ip },
             with: -> { redirect_to new_session_path, alert: "ログイン試行が多すぎます。しばらく待ってから再試行してください。" }
end
```

**オプション**:

| オプション | 意味 |
|---|---|
| `to:` | 制限回数 |
| `within:` | 期間 |
| `only:` | 対象アクション |
| `by:` | キー（デフォルトは IP アドレス） |
| `with:` | 制限時の処理（デフォルトは 429 レスポンス） |

---

## 6. Content Security Policy (CSP)

CSP は XSS（クロスサイトスクリプティング）攻撃を軽減する HTTP ヘッダーです。

```ruby
# config/initializers/content_security_policy.rb
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src  :self
    policy.style_src   :self, :unsafe_inline  # Tailwind CSS のために必要
    policy.img_src     :self, :data
    policy.connect_src :self
    policy.font_src    :self
  end

  # Nonce を使うとインラインスクリプトを安全に許可できる
  config.content_security_policy_nonce_generator = ->(request) { request.session.id.to_s }
  config.content_security_policy_nonce_directives = %w[script-src]
end
```

**Rails のデフォルトセキュリティヘッダー** (設定不要で自動付与):

```
X-Frame-Options: SAMEORIGIN          # クリックジャッキング防止
X-Content-Type-Options: nosniff     # MIME スニッフィング防止
Referrer-Policy: strict-origin-when-cross-origin
```

---

## 7. セキュリティスキャン

```bash
# Rails アプリの静的セキュリティ解析
bundle exec brakeman --no-pager

# Gem の脆弱性チェック
bundle exec bundler-audit check --update
```

CI でも自動実行されます (`bin/ci`)。

---

## 演習問題

### 基本
1. `CommentPolicy` に `update?` を追加してください。コメント投稿者のみ編集できるようにしてください

### 応用
2. `PasswordsController` にもレート制限を追加してください。パスワードリセットリクエストは15分間に3回まで

### チャレンジ
3. `admin` フラグを User に追加し、`PostPolicy` を修正して admin ユーザーはすべての投稿を削除できるようにしてください
