# 投稿の公開ユースケース
# Clean Architecture: ユースケース層。フレームワーク依存なし。
# 使い方: result = PublishPostService.call(post, user)
#          result.success? / result.post / result.error
class PublishPostService
  Result = Struct.new(:success?, :post, :error, keyword_init: true)

  def self.call(post, user)
    new(post, user).call
  end

  def initialize(post, user)
    @post = post
    @user = user
  end

  def call
    return failure("自分の投稿のみ公開できます") unless @post.author == @user
    return failure("すでに公開されています") if @post.published?

    if @post.update(published_at: Time.current)
      # Phase 5: Solid Queue でバックグラウンドジョブを非同期実行
      # after_commit フックと同等の動作 (トランザクション後にエンキュー)
      PostPublishedNotificationJob.perform_later(@post.id)
      Result.new(success?: true, post: @post, error: nil)
    else
      failure(@post.errors.full_messages.to_sentence)
    end
  end

  private

  def failure(message)
    Result.new(success?: false, post: @post, error: message)
  end
end
