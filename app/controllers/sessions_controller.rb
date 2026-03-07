class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  # Phase 4: Rails 8 組み込みのレート制限 (IP アドレスベース)
  # 3分間に10回以上ログインを試みると制限される
  rate_limit to: 10, within: 3.minutes, only: :create,
             by: -> { request.remote_ip },
             with: -> { redirect_to new_session_path, alert: "ログイン試行が多すぎます。しばらく待ってから再試行してください。" }

  def new
  end

  def create
    if user = User.authenticate_by(params.permit(:email_address, :password))
      start_new_session_for user
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: "Try another email address or password."
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end
end
