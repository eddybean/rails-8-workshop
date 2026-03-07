# Rails 8.1.2 ワークショップ

Rails 8.1.2 の主要機能を段階的に学べるワークショップアプリです。

**対象者**: 他の言語・フレームワーク（Django, Spring, Express等）の経験があるが、Rails は未経験のエンジニア

詳細なドキュメントは [docs/README.md](docs/README.md) を参照してください。

---

## クイックスタート

```bash
# 依存関係のインストール
bundle install

# データベースのセットアップ
bin/rails db:setup

# 開発サーバーの起動
bin/dev
```

→ `http://localhost:3000` を開く

---

## テスト

```bash
# 全テストを実行
bin/rails test

# CI 全体 (セキュリティスキャン + テスト)
bin/ci
```

---

## 技術スタック

| 分類 | 技術 |
|---|---|
| 言語 | Ruby 4.0.1 |
| フレームワーク | Rails 8.1.2 |
| データベース | SQLite3 |
| フロントエンド | Hotwire (Turbo + Stimulus) + Tailwind CSS |
| 認証 | Rails 組み込み (`rails generate authentication`) |
| 認可 | Pundit |
| バックグラウンドジョブ | Solid Queue |
| キャッシュ | Solid Cache |
| テスト | Minitest + Fixtures |

---

## 学習フェーズ

| タグ | フェーズ |
|---|---|
| `workshop/00-start` | 空のアプリ |
| `workshop/01-foundation` | 認証・Active Record・CRUD |
| `workshop/02-business-logic` | Service Layer・Query Objects |
| `workshop/03-hotwire` | Turbo Drive・Frames・Streams・Stimulus |
| `workshop/04-security` | Pundit 認可・Rate Limiting |
| `workshop/05-infrastructure` | Solid Queue・Job Continuations・CI |
