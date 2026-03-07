# Phase 5: Infrastructure - Solid Stack・Active Job Continuations・CI

## 学習目標

- Solid Queue でバックグラウンドジョブを実装できる（Redis 不要）
- Active Job Continuations（Rails 8.1）でジョブの中断・再開を実装できる
- `bin/ci` で CI パイプラインをローカルで実行できる
- Rails 8 の「Solid Stack」の思想を理解する

---

## Rails 8 の「Solid Stack」とは

Rails 8 では、Redis・Sidekiq・Memcached などの外部サービスを**データベースで代替**します。

| 機能 | 従来 | Rails 8 |
|---|---|---|
| バックグラウンドジョブ | Sidekiq + Redis | Solid Queue (SQLite/PostgreSQL) |
| キャッシュ | Memcached/Redis | Solid Cache |
| WebSocket | Redis Pub/Sub | Solid Cable |

**メリット**: インフラがシンプル。`rails new` だけで本番利用可能な構成が揃う。

---

## 1. Solid Queue

### 設定 (config/queue.yml)

```yaml
default: &default
  workers:
    # ❌ queues: "*" は使わない (パフォーマンス低下)
    - queues: [default, mailers]  # ✅ キュー名を明示する
      threads: 5
    - queues: [critical]
      threads: 3
```

### ジョブの実装

```ruby
class PostPublishedNotificationJob < ApplicationJob
  queue_as :default

  # SocketError 時に指数バックオフで最大3回リトライ
  retry_on SocketError, wait: :polynomially_longer, attempts: 3

  # デシリアライズできない場合はリトライしない
  discard_on ActiveJob::DeserializationError

  def perform(post_id)
    post = Post.find(post_id)
    # ... 処理 ...
  end
end
```

### ジョブのエンキュー

```ruby
# 非同期実行 (Solid Queue に追加)
PostPublishedNotificationJob.perform_later(post.id)

# 即時実行 (テスト・デバッグ用)
PostPublishedNotificationJob.perform_now(post.id)
```

**重要**: ジョブには `post.id` (ID) を渡し、`post` オブジェクトそのものは渡さないこと。
シリアライズ・デシリアライズの際に古いデータが使われる可能性があります。

---

## 2. Active Job Continuations (Rails 8.1 新機能)

長時間ジョブが Kamal のデプロイ（デフォルト30秒シャットダウン）で中断されても、再起動後に続きから再開できる仕組みです。

```ruby
class PostBulkExportJob < ApplicationJob
  include ActiveJob::Continuations  # Rails 8.1 で追加

  def perform(user_id)
    user = User.find(user_id)

    user.posts.find_each do |post|
      export_post(post)

      # 10件ごとにチェックポイントを保存
      # シャットダウン時: ここからジョブが再エンキューされる
      checkpoint! if post.id % 10 == 0
    end
  end
end
```

**`checkpoint!` の仕組み**:
1. ジョブの現在の引数・実行位置をシリアライズ
2. Solid Queue に再エンキュー
3. 現在の実行を終了

---

## 3. Local CI (Rails 8.1)

`config/ci.rb` でローカルで CI を再現できます。

```bash
# CI を全て実行
bin/ci
```

実行されるステップ:
1. セットアップ (`bin/setup`)
2. RuboCop (スタイルチェック)
3. bundler-audit (Gem の脆弱性)
4. Brakeman (セキュリティ静的解析)
5. テスト (`bin/rails test`)
6. シードデータのテスト

---

## 演習問題

### 基本
1. `CommentNotificationJob` を作成し、投稿者への通知をバックグラウンドで行ってください。コメントが作成されたら `CommentsController` からエンキューしてください

### 応用
2. `UserStatsJob` を作成し、ユーザーの投稿数・コメント数・閲覧数を集計して User モデルに保存してください。毎日深夜に実行するスケジュールを `config/recurring.yml` に設定してください

### チャレンジ
3. `PostBulkExportJob` を改良し、エクスポート済みの件数を Redis ではなく DB (例: `ExportProgress` モデル) に保存し、進捗を UI でリアルタイム表示してください（Turbo Stream との組み合わせ）
