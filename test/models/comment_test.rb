require "test_helper"

class CommentTest < ActiveSupport::TestCase
  test "有効なパラメータで保存できる" do
    comment = Comment.new(
      body: "有効なコメントです。",
      post: posts(:published_post),
      author: users(:bob)
    )
    assert comment.valid?
  end

  test "body は必須" do
    comment = Comment.new(post: posts(:published_post), author: users(:bob))
    assert_not comment.valid?
    assert_includes comment.errors[:body], "can't be blank"
  end

  test "body は2文字以上" do
    comment = Comment.new(body: "a", post: posts(:published_post), author: users(:bob))
    assert_not comment.valid?
  end

  test "body は2000文字以内" do
    comment = Comment.new(body: "a" * 2001, post: posts(:published_post), author: users(:bob))
    assert_not comment.valid?
  end

  test "post との belongs_to アソシエーションを持つ" do
    assert_equal posts(:published_post), comments(:first_comment).post
  end

  test "author との belongs_to アソシエーションを持つ" do
    assert_equal users(:bob), comments(:first_comment).author
  end
end
