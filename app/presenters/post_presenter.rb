# 投稿の表示ロジックをビューから分離するプレゼンターオブジェクト
# Clean Architecture: Interface Adapters 層。ビューとモデルの変換を担当。
# 使い方: presenter = PostPresenter.new(@post, self)  # view context は self
#          presenter.status_badge → HTML タグ
#          presenter.author_display_name → "Alice Yamada"
class PostPresenter
  def initialize(post, view_context)
    @post = post
    @h = view_context
  end

  # 公開状態をバッジで表現
  def status_badge
    if @post.published?
      @h.content_tag(:span, "公開中",
        class: "px-2 py-1 text-xs font-medium bg-green-100 text-green-800 rounded-full")
    else
      @h.content_tag(:span, "下書き",
        class: "px-2 py-1 text-xs font-medium bg-yellow-100 text-yellow-800 rounded-full")
    end
  end

  # 公開日時を日本語でフォーマット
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
