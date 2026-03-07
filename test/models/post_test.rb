require "test_helper"

class PostTest < ActiveSupport::TestCase
  test "有効なパラメータで保存できる" do
    post = Post.new(
      title: "有効な投稿タイトル",
      body: "十分な長さの本文です。テスト用のコンテンツです。",
      author: users(:alice)
    )
    assert post.valid?
  end

  test "title は必須" do
    post = Post.new(body: "本文", author: users(:alice))
    assert_not post.valid?
    assert_includes post.errors[:title], "can't be blank"
  end

  test "title は3文字以上" do
    post = Post.new(title: "ab", body: "十分な長さの本文です。", author: users(:alice))
    assert_not post.valid?
  end

  test "body は必須" do
    post = Post.new(title: "タイトル", author: users(:alice))
    assert_not post.valid?
    assert_includes post.errors[:body], "can't be blank"
  end

  test "body は10文字以上" do
    post = Post.new(title: "タイトル", body: "短すぎ", author: users(:alice))
    assert_not post.valid?
  end

  test "scope :published は published_at が現在以前の投稿を返す" do
    published = Post.published.to_a
    assert_includes published, posts(:published_post)
    assert_includes published, posts(:bobs_post)
    assert_not_includes published, posts(:draft_post)
  end

  test "scope :draft は published_at が nil の投稿を返す" do
    drafts = Post.draft.to_a
    assert_includes drafts, posts(:draft_post)
    assert_not_includes drafts, posts(:published_post)
  end

  test "scope :recent は最新順に並ぶ" do
    posts = Post.published.recent.to_a
    assert posts.first.created_at >= posts.last.created_at
  end

  test "#published? は公開済みの場合 true を返す" do
    assert posts(:published_post).published?
    assert_not posts(:draft_post).published?
  end

  test "author との belongs_to アソシエーションを持つ" do
    assert_equal users(:alice), posts(:published_post).author
  end

  test "has_many :comments アソシエーションを持つ" do
    assert_respond_to posts(:published_post), :comments
  end
end
