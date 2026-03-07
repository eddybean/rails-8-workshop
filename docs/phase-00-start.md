# Phase 0: 環境構築 - Rails のインストール・初期設定

## 学習目標

- mise を使って Ruby のバージョンを管理できる
- `rails new` で生成されるファイル構造を理解する
- `bin/dev` で開発サーバーを起動できる
- Rails のディレクトリ構造と各フォルダの役割を把握する

---

## 前提条件

| ツール | バージョン | 確認コマンド |
|---|---|---|
| Ruby | 4.0.1 | `ruby -v` |
| Rails | 8.1.2 | `rails -v` |
| SQLite3 | 3.x | `sqlite3 --version` |
| Node.js | 18+ | `node -v` |

---

## 1. mise による Ruby バージョン管理

このリポジトリは [mise](https://mise.jdx.dev/) でRubyのバージョンを管理しています。

```bash
# mise のインストール (macOS)
curl https://mise.run | sh

# このプロジェクトのディレクトリに移動後、Rubyをインストール
mise install   # mise.toml に記載されたバージョンを自動インストール

# 確認
ruby -v  # → ruby 4.0.1 ...
```

**他ツールとの比較**:
- Python の `pyenv` + `venv` に相当
- Node.js の `nvm` + `.nvmrc` に相当
- Java の `SDKMAN!` に相当

---

## 2. セットアップ手順

```bash
# 1. リポジトリをクローン
git clone <このリポジトリのURL>
cd rails-8-workshop

# 2. Rubyのインストール
mise install

# 3. Gemの依存関係をインストール
bundle install

# 4. データベースの作成・マイグレーション・シードデータ投入
bin/rails db:setup

# 5. 開発サーバーの起動
bin/dev
```

ブラウザで `http://localhost:3000` を開いてください。

---

## 3. `bin/dev` と `bin/rails server` の違い

```bash
bin/dev          # Procfile.dev に記載された複数プロセスを同時起動
bin/rails server # Rails サーバーのみ起動 (CSS のビルドが走らない)
```

このプロジェクトでは Tailwind CSS のウォッチャーも同時に起動する必要があるため、`bin/dev` を使います。

---

## 4. Rails のディレクトリ構造

```
rails-8-workshop/
├── app/                    # アプリケーションのコード
│   ├── controllers/        # HTTP リクエストを処理するクラス
│   ├── models/             # データとビジネスロジック
│   ├── views/              # HTML テンプレート (ERB)
│   ├── javascript/         # Stimulus コントローラー等
│   └── assets/             # CSS, 画像
│
├── config/                 # 設定ファイル
│   ├── routes.rb           # URL ルーティング
│   ├── database.yml        # DB 接続設定
│   └── environments/       # 環境別設定 (development, test, production)
│
├── db/                     # データベース関連
│   ├── migrate/            # マイグレーションファイル
│   ├── schema.rb           # 現在のスキーマ (自動生成)
│   └── seeds.rb            # 初期データ
│
├── test/                   # テスト
│   ├── models/
│   ├── controllers/
│   └── fixtures/           # テスト用データ (YAML)
│
├── Gemfile                 # 依存 Gem の定義
├── Gemfile.lock            # Gem バージョンのロック
├── Procfile.dev            # 開発サーバーのプロセス定義
└── mise.toml               # Ruby バージョン指定
```

---

## 5. 各フェーズの切り替え方法

各フェーズの完成状態は Git タグで管理されています。

```bash
# タグ一覧を確認
git tag

# Phase 1 の完成状態を見る
git checkout workshop/01-foundation
bin/rails db:migrate   # そのフェーズのマイグレーションを実行
bin/dev

# 元に戻す (main = 全機能実装済み)
git checkout main
```

---

## 確認チェックリスト

- [ ] `ruby -v` で 4.0.1 が表示される
- [ ] `bundle install` がエラーなく完了する
- [ ] `bin/rails db:setup` がエラーなく完了する
- [ ] `bin/dev` でサーバーが起動する
- [ ] `http://localhost:3000` でブログ一覧が表示される
- [ ] `bin/rails routes` でルート一覧が表示される

---

## 次のフェーズへ

環境が整ったら [Phase 1: Foundation](phase-01-foundation.md) に進んでください。
認証・Active Record・CRUD の実装を学びます。
