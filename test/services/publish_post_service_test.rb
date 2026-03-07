require "test_helper"

class PublishPostServiceTest < ActiveSupport::TestCase
  test "下書き投稿を公開できる" do
    post   = posts(:draft_post)
    author = users(:alice)

    result = PublishPostService.call(post, author)

    assert result.success?
    assert result.post.published?
    assert_not_nil result.post.published_at
  end

  test "他ユーザーの投稿は公開できない" do
    post = posts(:draft_post)
    bob  = users(:bob)

    result = PublishPostService.call(post, bob)

    assert_not result.success?
    assert_includes result.error, "自分の投稿"
  end

  test "すでに公開済みの投稿はエラーを返す" do
    post   = posts(:published_post)
    author = users(:alice)

    result = PublishPostService.call(post, author)

    assert_not result.success?
    assert_includes result.error, "公開"
  end
end
