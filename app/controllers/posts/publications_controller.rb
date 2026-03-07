# 投稿の「公開/非公開」を RESTful リソースとして表現するコントローラー
#
# Rails の RESTful 設計原則:
#   非標準アクション (publish, unpublish) を作るのではなく、
#   新しいリソース (publication) の create/destroy で表現する。
#
# ルート:
#   POST   /posts/:post_id/publication → create (公開する)
#   DELETE /posts/:post_id/publication → destroy (下書きに戻す)
module Posts
  class PublicationsController < ApplicationController
    before_action :require_authentication
    before_action :set_post

    def create
      result = PublishPostService.call(@post, Current.user)

      if result.success?
        redirect_to @post, notice: "投稿を公開しました"
      else
        redirect_to @post, alert: result.error
      end
    end

    def destroy
      unless @post.author == Current.user
        return redirect_to @post, alert: "この操作は許可されていません"
      end

      @post.update!(published_at: nil)
      redirect_to @post, notice: "下書きに戻しました", status: :see_other
    end

    private

    def set_post
      @post = Post.find(params[:post_id])
    end
  end
end
