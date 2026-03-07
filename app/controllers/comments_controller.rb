class CommentsController < ApplicationController
  before_action :require_authentication
  before_action :set_post
  before_action :set_comment, only: [ :destroy ]

  def create
    @comment = @post.comments.build(comment_params.merge(author: Current.user))
    if @comment.save
      # Phase 3: Turbo Stream で複数の DOM 要素を一度に更新
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to @post, notice: "コメントを追加しました" }
      end
    else
      @comments = @post.comments.includes(:author).recent
      render "posts/show", status: :unprocessable_entity
    end
  end

  def destroy
    unless @comment.author == Current.user
      return redirect_to @post, alert: "この操作は許可されていません"
    end

    @comment.destroy!
    redirect_to @post, notice: "コメントを削除しました", status: :see_other
  end

  private

  def set_post
    @post = Post.find(params[:post_id])
  end

  def set_comment
    @comment = @post.comments.find(params[:id])
  end

  def comment_params
    params.expect(comment: [ :body ])
  end
end
