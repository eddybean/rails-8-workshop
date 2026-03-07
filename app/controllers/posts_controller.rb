class PostsController < ApplicationController
  before_action :require_authentication, except: [ :index, :show ]
  before_action :set_post, only: [ :show, :edit, :update, :destroy ]

  def index
    # Phase 4: Pundit Scope で認可に基づいた投稿の絞り込み
    @posts = policy_scope(Post).includes(:author).recent
  end

  def show
    @comment = Comment.new
    @comments = @post.comments.includes(:author).recent
  end

  def new
    @post = Post.new
    authorize @post
  end

  def create
    @post = Current.user.posts.build(post_params)
    authorize @post
    if @post.save
      redirect_to @post, notice: "投稿を作成しました"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @post
  end

  def update
    authorize @post
    if @post.update(post_params)
      redirect_to @post, notice: "投稿を更新しました"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @post
    @post.destroy!
    redirect_to posts_url, notice: "投稿を削除しました", status: :see_other
  end

  private

  def set_post
    @post = Post.find(params[:id])
  end

  def post_params
    params.expect(post: [ :title, :body, :published_at ])
  end
end
