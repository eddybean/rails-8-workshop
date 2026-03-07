require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "GET /registration/new は登録フォームを表示する" do
    get new_registration_url
    assert_response :success
  end

  test "POST /registration は有効なパラメーターでユーザーを作成しログインする" do
    assert_difference("User.count") do
      post registration_url, params: {
        user: {
          name: "新しいユーザー",
          email_address: "newuser@example.com",
          password: "securepassword123",
          password_confirmation: "securepassword123"
        }
      }
    end

    assert_redirected_to root_url
    # セッションが開始されていること（ログイン済み状態）
    follow_redirect!
    assert_response :success
  end

  test "POST /registration はメールアドレスが重複している場合はエラーになる" do
    assert_no_difference("User.count") do
      post registration_url, params: {
        user: {
          name: "重複ユーザー",
          email_address: users(:alice).email_address,
          password: "securepassword123",
          password_confirmation: "securepassword123"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "POST /registration はパスワードが短すぎる場合はエラーになる" do
    assert_no_difference("User.count") do
      post registration_url, params: {
        user: {
          name: "短いパスワード",
          email_address: "short@example.com",
          password: "short",
          password_confirmation: "short"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "POST /registration はパスワード確認が一致しない場合はエラーになる" do
    assert_no_difference("User.count") do
      post registration_url, params: {
        user: {
          name: "不一致ユーザー",
          email_address: "mismatch@example.com",
          password: "securepassword123",
          password_confirmation: "differentpassword123"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "ログイン済みユーザーは登録フォームにアクセスできる（リダイレクトなし）" do
    sign_in_as users(:alice)
    get new_registration_url
    # allow_unauthenticated_access が設定されているため、認証済みでもアクセス可能
    assert_response :success
  end
end
