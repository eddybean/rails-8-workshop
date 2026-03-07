# 投稿に関する複雑なクエリを集約するクエリオブジェクト
# Clean Architecture: リポジトリ層の代替。テスト可能で再利用可能。
# 使い方: PostsQuery.new.published
#          PostsQuery.new(user.posts).drafts_for(user)
class PostsQuery
  def initialize(relation = Post.all)
    @relation = relation
  end

  # 公開済み投稿を最新順で返す（N+1 防止の includes 付き）
  def published(limit: 20)
    @relation
      .published
      .includes(:author)
      .recent
      .limit(limit)
  end

  # ユーザーの下書き投稿を返す
  def drafts_for(user)
    @relation
      .draft
      .by_author(user)
      .recent
  end

  # ユーザーの投稿を返す
  def by_author(user, include_drafts: false)
    scope = @relation.by_author(user).recent
    include_drafts ? scope : scope.published
  end
end
