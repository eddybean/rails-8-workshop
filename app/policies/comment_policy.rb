# コメントリソースの認可ポリシー
class CommentPolicy < ApplicationPolicy
  # ログイン済みユーザーのみコメントできる
  def create? = user.present?

  # コメント投稿者のみ削除できる
  def destroy? = user.present? && record.author == user
end
