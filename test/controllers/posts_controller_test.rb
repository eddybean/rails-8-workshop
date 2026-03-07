require "test_helper"

class PostsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @alice = users(:alice)
    @bob   = users(:bob)
    @post  = posts(:published_post)
    @draft = posts(:draft_post)
  end

  # --- GET /posts ---

  test "GET /posts は公開投稿一覧を返す" do
    get posts_url
    assert_response :success
  end

  test "GET /posts は未認証でもアクセスできる" do
    get posts_url
    assert_response :success
  end

  # --- GET /posts/:id ---

  test "GET /posts/:id は公開投稿を表示する" do
    get post_url(@post)
    assert_response :success
  end

  # --- GET /posts/new ---

  test "GET /posts/new は認証済みユーザーにフォームを返す" do
    sign_in_as @alice
    get new_post_url
    assert_response :success
  end

  test "GET /posts/new は未認証ユーザーをリダイレクトする" do
    get new_post_url
    assert_redirected_to new_session_url
  end

  # --- POST /posts ---

  test "POST /posts は認証済みユーザーが投稿を作成できる" do
    sign_in_as @alice
    assert_difference("Post.count") do
      post posts_url, params: { post: { title: "新しい投稿タイトル", body: "十分な長さの本文です。テスト用のコンテンツです。" } }
    end
    assert_redirected_to post_url(Post.last)
  end

  test "POST /posts は未認証ユーザーをリダイレクトする" do
    assert_no_difference("Post.count") do
      post posts_url, params: { post: { title: "タイトル", body: "本文" } }
    end
    assert_redirected_to new_session_url
  end

  test "POST /posts はバリデーション失敗時に 422 を返す" do
    sign_in_as @alice
    assert_no_difference("Post.count") do
      post posts_url, params: { post: { title: "", body: "" } }
    end
    assert_response :unprocessable_entity
  end

  # --- GET /posts/:id/edit ---

  test "GET /posts/:id/edit は投稿者がアクセスできる" do
    sign_in_as @alice
    get edit_post_url(@post)
    assert_response :success
  end

  test "GET /posts/:id/edit は他ユーザーをリダイレクトする" do
    sign_in_as @bob
    get edit_post_url(@post)
    assert_redirected_to root_url
  end

  # --- PATCH /posts/:id ---

  test "PATCH /posts/:id は投稿者が更新できる" do
    sign_in_as @alice
    patch post_url(@post), params: { post: { title: "更新されたタイトル", body: @post.body } }
    assert_redirected_to post_url(@post)
    assert_equal "更新されたタイトル", @post.reload.title
  end

  test "PATCH /posts/:id は他ユーザーをリダイレクトする" do
    sign_in_as @bob
    patch post_url(@post), params: { post: { title: "不正な更新", body: @post.body } }
    assert_redirected_to root_url
    assert_not_equal "不正な更新", @post.reload.title
  end

  # --- DELETE /posts/:id ---

  test "DELETE /posts/:id は投稿者が削除できる" do
    sign_in_as @alice
    assert_difference("Post.count", -1) do
      delete post_url(@post)
    end
    assert_redirected_to posts_url
  end

  test "DELETE /posts/:id は他ユーザーをリダイレクトする" do
    sign_in_as @bob
    assert_no_difference("Post.count") do
      delete post_url(@post)
    end
    assert_redirected_to root_url
  end
end
