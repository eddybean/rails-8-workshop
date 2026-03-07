require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "有効なユーザーが保存できる" do
    user = User.new(email_address: "new@example.com", password: "password123secure", name: "テストユーザー")
    assert user.valid?
  end

  test "email_address を小文字・トリムに正規化する" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal "downcased@example.com", user.email_address
  end

  test "email_address は必須" do
    user = User.new(password: "password123secure")
    assert_not user.valid?
    assert_includes user.errors[:email_address], "can't be blank"
  end

  test "email_address は一意" do
    existing = users(:alice)
    user = User.new(email_address: existing.email_address, password: "password123secure")
    assert_not user.valid?
  end

  test "パスワードは12文字以上" do
    user = User.new(email_address: "short@example.com", password: "short")
    assert_not user.valid?
    assert_includes user.errors[:password], "is too short (minimum is 12 characters)"
  end

  test "has_many :posts でアソシエーションを持つ" do
    assert_respond_to users(:alice), :posts
  end

  test "has_many :comments でアソシエーションを持つ" do
    assert_respond_to users(:alice), :comments
  end
end
