# 投稿リソースの認可ポリシー
# Pundit: クリーンアーキテクチャの「エンティティ」に近い。フレームワーク依存なし。
# コントローラーで authorize @post を呼ぶとこのポリシーが実行される
class PostPolicy < ApplicationPolicy
  # 誰でも投稿一覧を見られる
  def index? = true

  # 誰でも投稿を見られる
  def show? = true

  # ログイン済みユーザーのみ投稿を作成できる
  def create? = user.present?
  def new?    = create?

  # 投稿者のみ編集できる
  def edit?   = owner?
  def update? = owner?

  # 投稿者のみ削除できる
  def destroy? = owner?

  # ログイン状態によって見える投稿を変える
  class Scope < ApplicationPolicy::Scope
    def resolve
      if user
        scope.all                # ログイン済みは全投稿（下書き含む）
      else
        scope.published          # 未ログインは公開済みのみ
      end
    end
  end

  private

  def owner?
    user.present? && record.author == user
  end
end
