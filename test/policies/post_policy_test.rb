require "test_helper"

class PostPolicyTest < ActiveSupport::TestCase
  # Pundit のテストは Policy オブジェクトを直接インスタンス化する
  # ビジネスロジックがフレームワークから独立していることを確認できる

  setup do
    @alice = users(:alice)
    @bob   = users(:bob)
    @published = posts(:published_post)  # author: alice
    @draft     = posts(:draft_post)      # author: alice
  end

  # --- index / show ---
  test "誰でも投稿一覧を見られる" do
    assert PostPolicy.new(nil, Post).index?
    assert PostPolicy.new(@bob, Post).index?
  end

  test "誰でも投稿を見られる" do
    assert PostPolicy.new(nil, @published).show?
    assert PostPolicy.new(@bob, @published).show?
  end

  # --- create ---
  test "ログイン済みユーザーは投稿を作成できる" do
    assert PostPolicy.new(@alice, Post.new).create?
  end

  test "未ログインユーザーは投稿を作成できない" do
    assert_not PostPolicy.new(nil, Post.new).create?
  end

  # --- edit / update ---
  test "投稿者は編集できる" do
    assert PostPolicy.new(@alice, @published).edit?
    assert PostPolicy.new(@alice, @published).update?
  end

  test "他のユーザーは編集できない" do
    assert_not PostPolicy.new(@bob, @published).edit?
    assert_not PostPolicy.new(@bob, @published).update?
  end

  test "未ログインユーザーは編集できない" do
    assert_not PostPolicy.new(nil, @published).edit?
  end

  # --- destroy ---
  test "投稿者は削除できる" do
    assert PostPolicy.new(@alice, @published).destroy?
  end

  test "他のユーザーは削除できない" do
    assert_not PostPolicy.new(@bob, @published).destroy?
  end

  # --- Scope ---
  test "未ログイン時は公開済み投稿のみ見える" do
    scope = PostPolicy::Scope.new(nil, Post.all).resolve
    assert_includes scope, posts(:published_post)
    assert_not_includes scope, posts(:draft_post)
  end

  test "ログイン済みは全投稿が見える" do
    scope = PostPolicy::Scope.new(@alice, Post.all).resolve
    assert_includes scope, posts(:published_post)
    assert_includes scope, posts(:draft_post)
  end
end
