# Phase 1: Foundation - 認証・Active Record・CRUD

## 学習目標

- Rails の「Convention over Configuration」を理解する
- Active Record でモデル・バリデーション・アソシエーションを実装できる
- 7つの RESTful アクションを正しく設計できる
- `rails generate authentication` でセキュアな認証を生成できる
- `params.expect` (Rails 8+) で Strong Parameters を扱える
- Minitest + Fixtures でテストを書ける

---

## 1. Convention over Configuration

Rails の最大の特徴は「命名規則に従うと自動的に動く」ことです。

```
クラス名 User → テーブル名 users
クラス名 Post → テーブル名 posts
ファイル app/models/user.rb → クラス User
ファイル app/controllers/posts_controller.rb → クラス PostsController
```

**Django との違い**: Django は `models.py` でモデルを定義してから URL を `urls.py` でマッピングしますが、Rails は `resources :posts` 一行で7つのルートが自動生成されます。

---

## 2. Rails 8 組み込み認証

```bash
rails generate authentication
```

このコマンドで生成されるもの:
- `User` モデル（`has_secure_password`、bcrypt で安全なパスワードハッシュ）
- `Session` モデル（ログインセッション管理）
- `Current` クラス（`ActiveSupport::CurrentAttributes` でリクエストスコープの状態管理）
- `SessionsController`（ログイン/ログアウト）
- `Authentication` concern（`require_authentication`、`Current.user`）

**Spring との違い**: Spring Security の複雑な設定なしに、1コマンドで完全な認証機構が生成されます。

```ruby
# 認証済みユーザーは Current.user で取得
@post = Current.user.posts.build(post_params)
```

---

## 3. Active Record の設計

### マイグレーション: null:false と default: を明示する

```ruby
create_table :posts do |t|
  t.string     :title,  null: false          # NULL を禁止
  t.text       :body,   null: false
  t.datetime   :published_at                  # NULL = 下書き
  t.references :author, null: false,
                         foreign_key: { to_table: :users }  # 外部キーを明示

  t.timestamps null: false
end
```

**なぜ `null: false` が重要か**: アプリ側のバリデーションはレースコンディションで回避される場合があります。DB 制約は最後の砦です。

### スコープ: 単一責任の lambda を使う

```ruby
scope :published, -> { where.not(published_at: nil).where("published_at <= ?", Time.current) }
scope :draft,     -> { where(published_at: nil) }
scope :recent,    -> { order(created_at: :desc) }
```

**lambda を使う理由**: クラスロード時ではなく、呼び出し時に評価されます。`Time.current` が正しい時刻を返すために必須。

---

## 4. 7つの RESTful アクション

Rails のコントローラーは原則としてこの7つのアクションのみ持ちます:

| アクション | HTTP | パス | 説明 |
|---|---|---|---|
| `index` | GET | `/posts` | 一覧 |
| `show` | GET | `/posts/:id` | 詳細 |
| `new` | GET | `/posts/new` | 作成フォーム |
| `create` | POST | `/posts` | 作成 |
| `edit` | GET | `/posts/:id/edit` | 編集フォーム |
| `update` | PATCH | `/posts/:id` | 更新 |
| `destroy` | DELETE | `/posts/:id` | 削除 |

**「公開する」機能を追加したい場合**: `posts#publish` を追加するのではなく、**新しいリソース** `PostPublicationsController` を作ります（Phase 2 参照）。

---

## 5. params.expect (Rails 8+)

```ruby
# Rails 8 推奨: 型チェック付きで予期しない型を拒否する
post_params = params.expect(post: [:title, :body, :published_at])

# Rails 7 互換 (今も使える)
post_params = params.require(:post).permit(:title, :body, :published_at)
```

---

## 演習問題

### 基本
1. `Post` モデルに `view_count` カラム (integer, デフォルト 0) を追加するマイグレーションを書いてください
2. `scope :popular` を追加して、`view_count >= 100` の投稿を返すようにしてください

### 応用
3. `User` に `admin` フラグ (boolean) を追加し、admin ユーザーは他のユーザーの投稿を削除できるようにしてください（`PostsController#destroy` を修正）

### チャレンジ
4. `Tag` モデルを作成し、`Post` と多対多のアソシエーション（`has_and_belongs_to_many` または `has_many :through`）を実装してください
