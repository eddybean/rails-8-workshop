require "test_helper"

class PostsQueryTest < ActiveSupport::TestCase
  test "#published は公開済み投稿を返す" do
    results = PostsQuery.new.published

    assert_includes results, posts(:published_post)
    assert_includes results, posts(:bobs_post)
    assert_not_includes results, posts(:draft_post)
  end

  test "#published は author を eager load する" do
    # N+1 が発生しないことを確認
    results = PostsQuery.new.published
    assert results.first.association(:author).loaded?
  end

  test "#drafts_for はユーザーの下書き投稿のみ返す" do
    results = PostsQuery.new.drafts_for(users(:alice))

    assert_includes results, posts(:draft_post)
    assert_not_includes results, posts(:published_post)
    assert_not_includes results, posts(:bobs_post)
  end

  test "#by_author はデフォルトで公開済みのみ返す" do
    results = PostsQuery.new.by_author(users(:alice))

    assert_includes results, posts(:published_post)
    assert_not_includes results, posts(:draft_post)
  end

  test "#by_author は include_drafts: true で下書きも含む" do
    results = PostsQuery.new.by_author(users(:alice), include_drafts: true)

    assert_includes results, posts(:published_post)
    assert_includes results, posts(:draft_post)
  end

  test "カスタムリレーションを注入できる" do
    alice_posts = Post.by_author(users(:alice))
    results = PostsQuery.new(alice_posts).published

    # Alice の公開済み投稿のみ
    assert_includes results, posts(:published_post)
    assert_not_includes results, posts(:bobs_post)
  end
end
