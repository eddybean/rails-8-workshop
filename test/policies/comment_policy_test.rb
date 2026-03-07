require "test_helper"

class CommentPolicyTest < ActiveSupport::TestCase
  setup do
    @alice   = users(:alice)
    @bob     = users(:bob)
    @comment = comments(:first_comment)  # author: bob
  end

  test "ログイン済みユーザーはコメントを作成できる" do
    assert CommentPolicy.new(@alice, Comment.new).create?
  end

  test "未ログインユーザーはコメントを作成できない" do
    assert_not CommentPolicy.new(nil, Comment.new).create?
  end

  test "コメント投稿者は削除できる" do
    assert CommentPolicy.new(@bob, @comment).destroy?
  end

  test "他のユーザーはコメントを削除できない" do
    assert_not CommentPolicy.new(@alice, @comment).destroy?
  end
end
