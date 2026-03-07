class PostsController < ApplicationController
  before_action :require_authentication, except: [ :index, :show ]
  before_action :set_post, only: [ :show, :edit, :update, :destroy ]
  before_action :require_ownership, only: [ :edit, :update, :destroy ]

  def index
    # Phase 2: Service Layer - PostsQuery でクエリロジックをコントローラーから分離
    @posts = PostsQuery.new.published
  end

  def show
    @comment = Comment.new
    @comments = @post.comments.includes(:author).recent
  end

  def new
    @post = Post.new
  end

  def create
    @post = Current.user.posts.build(post_params)
    if @post.save
      redirect_to @post, notice: "投稿を作成しました"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @post.update(post_params)
      redirect_to @post, notice: "投稿を更新しました"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @post.destroy!
    redirect_to posts_url, notice: "投稿を削除しました", status: :see_other
  end

  private

  def set_post
    @post = Post.find(params[:id])
  end

  def require_ownership
    unless @post.author == Current.user
      redirect_to root_url, alert: "この操作は許可されていません"
    end
  end

  def post_params
    params.expect(post: [ :title, :body, :published_at ])
  end
end
