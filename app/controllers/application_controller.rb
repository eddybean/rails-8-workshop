class ApplicationController < ActionController::Base
  include Authentication
  # Phase 4: Pundit の認可を全コントローラーで使えるようにする
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # 認可エラーを共通ハンドリング
  rescue_from Pundit::NotAuthorizedError, with: :handle_not_authorized

  # Pundit に現在のユーザーを渡す (Current.user を使用)
  def pundit_user
    Current.user
  end

  private

  def handle_not_authorized
    redirect_to root_url, alert: "この操作は許可されていません"
  end
end
