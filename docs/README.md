# Rails 8.1.2 ワークショップ

Rails 8.1.2 の主要機能を段階的に学べるワークショップです。
**対象者**: 他の言語・フレームワーク（Django, Spring, Express 等）の経験があるが、Rails は未経験のエンジニア。

## アプリケーション概要

**ブログプラットフォーム**を題材にします。シンプルに見えますが、Rails の重要なパターンをすべて網羅しています。

- ユーザー認証（Rails 8 組み込み）
- 投稿の作成・編集・公開管理
- コメント機能（リアルタイム更新）
- 認可（誰が何を操作できるか）
- バックグラウンドジョブ

---

## 学習の流れ

| フェーズ | Git タグ | 内容 | 学習時間の目安 |
|---------|---------|------|-------------|
| Phase 0 | `workshop/00-start` | 環境確認・空のアプリ | 30分 |
| Phase 1 | `workshop/01-foundation` | 認証・Active Record・CRUD | 3〜5時間 |
| Phase 2 | `workshop/02-business-logic` | Service Layer・Query Objects・Presenter | 3〜5時間 |
| Phase 3 | `workshop/03-hotwire` | Turbo Drive・Frames・Streams・Stimulus | 3〜5時間 |
| Phase 4 | `workshop/04-security` | Pundit 認可・Rate Limiting | 2〜3時間 |
| Phase 5 | `workshop/05-infrastructure` | Solid Queue・Job Continuations・CI | 2〜3時間 |

---

## セットアップ

### 前提条件

- [mise](https://mise.jdx.dev/) がインストールされていること
- SQLite3 がインストールされていること

### 手順

```bash
git clone <このリポジトリの URL>
cd rails-8-workshop

# Ruby のインストール (mise.toml で指定されているバージョン)
mise install

# 依存関係のインストール
bundle install

# データベースのセットアップ
bin/rails db:setup

# 開発サーバーの起動 (Tailwind の自動ビルドも含む)
bin/dev
```

ブラウザで `http://localhost:3000` を開いてください。

---

## フェーズの切り替え方法

各フェーズの完成状態は Git タグで管理されています。

```bash
# Phase 1 の完成状態を確認する
git checkout workshop/01-foundation
bin/rails db:migrate
bin/dev

# Phase 3 の Turbo の動きを見る
git checkout workshop/03-hotwire
bin/dev

# 最新版 (全機能実装済み) に戻る
git checkout main
```

---

## 各フェーズのドキュメント

| ドキュメント | 内容 |
|---|---|
| [Phase 0: 環境構築](phase-00-start.md) | Rails のインストール・初期設定 |
| [Phase 1: Foundation](phase-01-foundation.md) | 認証・モデル・CRUD |
| [Phase 2: Business Logic](phase-02-business-logic.md) | Service Layer・Query Objects |
| [Phase 3: Hotwire](phase-03-hotwire.md) | Turbo・Stimulus |
| [Phase 4: Security](phase-04-security.md) | 認可・セキュリティ |
| [Phase 5: Infrastructure](phase-05-infrastructure.md) | Solid Queue・CI |

---

## テストの実行

```bash
# ユニット + インテグレーションテスト
bin/rails test

# CI 全体 (Brakeman + 脆弱性スキャン + テスト)
bin/ci
```

---

## ディレクトリ構造 (Phase 5 完了後)

```
app/
├── controllers/
│   ├── posts_controller.rb          # 7 アクション、Pundit 認可
│   ├── comments_controller.rb       # Turbo Stream 対応
│   └── posts/
│       └── publications_controller.rb  # RESTful 設計の例
├── models/
│   ├── user.rb                      # has_secure_password、validations
│   ├── post.rb                      # scope、belongs_to :author
│   └── comment.rb                   # belongs_to :post、:author
├── services/
│   └── publish_post_service.rb      # ユースケース: 投稿の公開
├── queries/
│   └── posts_query.rb               # 複雑なクエリを集約
├── presenters/
│   └── post_presenter.rb            # ビューの表示ロジック
├── policies/
│   ├── post_policy.rb               # Pundit: 投稿の認可
│   └── comment_policy.rb            # Pundit: コメントの認可
├── jobs/
│   ├── post_published_notification_job.rb  # Solid Queue バックグラウンドジョブ
│   └── post_bulk_export_job.rb             # Active Job Continuations (Rails 8.1)
└── javascript/
    └── controllers/
        └── character_count_controller.js   # Stimulus コントローラー
```
