require "test_helper"

class CommentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @alice   = users(:alice)
    @bob     = users(:bob)
    @post    = posts(:published_post)
    @comment = comments(:first_comment)
  end

  test "POST /posts/:post_id/comments は認証済みユーザーがコメントできる" do
    sign_in_as @alice
    assert_difference("Comment.count") do
      post post_comments_url(@post), params: { comment: { body: "新しいコメントです。" } }
    end
    assert_redirected_to post_url(@post)
  end

  test "POST /posts/:post_id/comments は未認証ユーザーをリダイレクトする" do
    assert_no_difference("Comment.count") do
      post post_comments_url(@post), params: { comment: { body: "コメント" } }
    end
    assert_redirected_to new_session_url
  end

  test "POST /posts/:post_id/comments はバリデーション失敗時に 422 を返す" do
    sign_in_as @alice
    assert_no_difference("Comment.count") do
      post post_comments_url(@post), params: { comment: { body: "" } }
    end
    assert_response :unprocessable_entity
  end

  test "DELETE /posts/:post_id/comments/:id はコメント投稿者が削除できる" do
    sign_in_as @bob  # first_comment の author は bob
    assert_difference("Comment.count", -1) do
      delete post_comment_url(@post, @comment)
    end
    assert_redirected_to post_url(@post)
  end

  test "DELETE /posts/:post_id/comments/:id は他ユーザーをリダイレクトする" do
    sign_in_as @alice  # alice は first_comment の author ではない
    assert_no_difference("Comment.count") do
      delete post_comment_url(@post, @comment)
    end
    # Phase 4: Pundit::NotAuthorizedError → root_url にリダイレクト
    assert_redirected_to root_url
  end
end
