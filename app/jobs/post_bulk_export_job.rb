# 大量の投稿をエクスポートするジョブ (Rails 8.1 の Active Job Continuations デモ)
#
# Active Job Continuations の仕組み:
#   1. checkpoint! を呼ぶと現在の状態をシリアライズしてジョブを再エンキュー
#   2. Kamal のデプロイ (デフォルト30秒シャットダウン) で中断されても続きから再開
#   3. Solid Queue が状態を DB に保存するため Redis 不要
#
# 使い方: PostBulkExportJob.perform_later(user_id)
class PostBulkExportJob < ApplicationJob
  include ActiveJob::Continuations  # Rails 8.1 の新機能

  queue_as :default

  def perform(user_id)
    user = User.find(user_id)

    Rails.logger.info "[PostBulkExportJob] #{user.email_address} の投稿エクスポートを開始"

    processed_count = 0

    user.posts.find_each do |post|
      export_post(post)
      processed_count += 1

      # 10件ごとにチェックポイントを保存
      # デプロイ等でシャットダウンが来た場合、ここから再開される
      if processed_count % 10 == 0
        Rails.logger.info "[PostBulkExportJob] #{processed_count} 件処理済み"
        checkpoint!
      end
    end

    Rails.logger.info "[PostBulkExportJob] エクスポート完了: 合計 #{processed_count} 件"
  end

  private

  def export_post(post)
    # 実際のアプリでは: CSV/JSON ファイルへの書き出し、S3 へのアップロードなど
    # ここでは学習目的でログ出力
    Rails.logger.debug "[PostBulkExportJob] エクスポート中: #{post.title}"
  end
end
