# 投稿公開時の通知ジョブ
# Solid Queue: データベースバックエンドで Redis 不要
# キュー: :default (config/queue.yml で設定済み)
class PostPublishedNotificationJob < ApplicationJob
  queue_as :default

  # ネットワークエラー時に指数バックオフで最大3回リトライ
  # 実際には Net::TimeoutError など具体的な例外を指定する
  # (Net::TimeoutError を使う場合は require "net/http" が必要)
  retry_on SocketError, wait: :polynomially_longer, attempts: 3

  # レコードが見つからない場合はリトライしない
  discard_on ActiveJob::DeserializationError

  def perform(post_id)
    post = Post.find(post_id)

    # 実際のアプリでは: フォロワーへのメール送信、プッシュ通知など
    # ここでは学習目的でログ出力
    Rails.logger.info "[PostPublishedNotificationJob] 投稿 '#{post.title}' (ID: #{post.id}) が公開されました"
  end
end
