# Phase 3: Hotwire - Turbo Drive・Turbo Frames・Turbo Streams・Stimulus

## 学習目標

- Hotwire の「HTML Over The Wire」という思想を理解する
- Turbo Drive のデフォルト動作と HTTP ステータスコードの関係を理解する
- Turbo Frames でページの一部を独立して更新できる
- Turbo Streams で複数の DOM 要素を一度に更新できる
- Stimulus で最小限の JavaScript を書ける

---

## Hotwire とは

Hotwire = HTML Over The Wire。サーバーが HTML を返し、ブラウザが差分を適用する。

**React/Vue との違い**:
- React: JSON を返してフロントが DOM を生成 → JS が複雑
- Hotwire: HTML を返してフレームワークが差分適用 → JS が最小限

**採用の判断基準**（この順で検討する）:
1. 普通のリンク + フォーム (Turbo Drive が自動処理)
2. 部分更新が必要 → **Turbo Frames**
3. 複数要素を一度に更新 → **Turbo Streams**
4. ちょっとした動作を追加 → **Stimulus**
5. どうしても必要なら → カスタム JavaScript

---

## 1. Turbo Drive

**何もしなくてもすでに動いています。**

Turbo Drive は `<a>` のクリックと `<form>` の送信を自動的に AJAX に変換します。Rails の `form_with` はデフォルトで Turbo 対応です。

### HTTP ステータスコードが重要

```ruby
def create
  @post = Post.new(post_params)
  if @post.save
    redirect_to @post  # 302 → Turbo がリダイレクト先の HTML で DOM を置き換え
  else
    render :new, status: :unprocessable_entity  # 422 → Turbo がフォームを再レンダリング
    # ❌ status: 200 ではフォームが更新されない！
  end
end
```

---

## 2. Turbo Frames

ページの特定部分だけを更新したいとき。インライン編集などに最適。

### 仕組み

同じ `id` を持つ `turbo_frame_tag` 同士がリンクする。

```erb
<!-- show ページ -->
<%= turbo_frame_tag "post-1-header" do %>
  <h1>タイトル</h1>
  <%= link_to "編集", edit_post_path(@post), data: { turbo_frame: "post-1-header" } %>
<% end %>

<!-- edit ページ (同じ ID！) -->
<%= turbo_frame_tag "post-1-header" do %>
  <%= form_with model: @post do |f| %>
    <%= f.text_field :title %>
    <%= f.submit %>
  <% end %>
<% end %>
```

「編集」リンクをクリックすると:
1. Turbo が `GET /posts/1/edit` をフェッチ
2. 同じ `id="post-1-header"` の frame を探す
3. show ページの frame の内容を edit ページの frame の内容に置き換える
4. **ページ遷移なし！**

---

## 3. Turbo Streams

1つのリクエストで複数の DOM 要素を同時に更新したいとき。コメント追加などに最適。

### コントローラー

```ruby
def create
  @comment = @post.comments.build(...)
  if @comment.save
    respond_to do |format|
      format.turbo_stream   # ← create.turbo_stream.erb を使う
      format.html { redirect_to @post }
    end
  end
end
```

### Turbo Stream ビュー (create.turbo_stream.erb)

```erb
<%# 1. コメント一覧の末尾にコメントを追加 %>
<%= turbo_stream.append "comments-list", @comment %>

<%# 2. コメント数を更新 %>
<%= turbo_stream.update "comment-count", @post.comments.count %>

<%# 3. フォームをリセット %>
<%= turbo_stream.replace "comment-form" do %>
  <div id="comment-form">
    <%= render "comments/form", post: @post, comment: Comment.new %>
  </div>
<% end %>
```

利用可能なアクション: `append`, `prepend`, `replace`, `update`, `remove`, `before`, `after`

**HTML の `id` が重要**: Turbo Stream のターゲットは DOM の `id` 属性で指定します。`<div id="comments-list">` のように設定しておく必要があります。

---

## 4. Stimulus

Hotwire で解決できない小さな JavaScript の動作を追加するためのフレームワーク。

### 3つの基本概念

```javascript
export default class extends Controller {
  // targets: document.querySelector の代わりに DOM 要素を参照する
  static targets = ["input", "count"]

  // values: HTML から設定値を受け取る
  static values = { max: { type: Number, default: 2000 } }

  // actions: data-action 属性でイベントとメソッドをバインド
  update() {
    const remaining = this.maxValue - this.inputTarget.value.length
    this.countTarget.textContent = `残り ${remaining} 文字`
  }
}
```

### HTML との対応

```erb
<div data-controller="character-count"
     data-character-count-max-value="2000">
  <textarea data-character-count-target="input"
            data-action="input->character-count#update"></textarea>
  <span data-character-count-target="count"></span>
</div>
```

**命名規則**: `character-count` コントローラー → `character_count_controller.js`

---

## 演習問題

### 基本
1. 投稿一覧 (`posts/index.html.erb`) を Turbo Frame でラップし、ページ遷移なしにページングを実装してください（`pagy` gem を使ってもOK）

### 応用
2. コメントの削除も Turbo Stream で対応してください。削除後に `#comments-list` から該当コメントを除去してください（`turbo_stream.remove` を使用）

### チャレンジ
3. `like_controller.js` という Stimulus コントローラーを作成し、投稿に「いいね」ボタンを実装してください。クリック時に非同期でサーバーにリクエストを送り、カウントを更新してください
