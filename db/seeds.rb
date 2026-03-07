# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# --- デフォルトユーザー ---
# bin/rails db:setup または bin/rails db:seed で作成される
# パスワードはすべて "password123secure"

alice = User.find_or_create_by!(email_address: "alice@example.com") do |u|
  u.name = "Alice"
  u.password = "password123secure"
  u.password_confirmation = "password123secure"
end

bob = User.find_or_create_by!(email_address: "bob@example.com") do |u|
  u.name = "Bob"
  u.password = "password123secure"
  u.password_confirmation = "password123secure"
end

puts "シードデータを作成しました:"
puts "  alice@example.com / password123secure"
puts "  bob@example.com   / password123secure"

# --- サンプル投稿 ---
Post.find_or_create_by!(title: "Rails 8 へようこそ", author: alice) do |p|
  p.body = "Rails 8 には Solid Stack（Solid Queue / Cache / Cable）が搭載され、Redis なしで本番利用できるようになりました。"
  p.published_at = 1.day.ago
end

Post.find_or_create_by!(title: "Hotwire でリアルタイム UI を構築する", author: alice) do |p|
  p.body = "Turbo Drive、Turbo Frames、Turbo Streams を組み合わせると、JavaScript を最小限に抑えながらリアクティブな UI を作れます。"
  p.published_at = Time.current
end

Post.find_or_create_by!(title: "下書き: Solid Queue 入門", author: bob) do |p|
  p.body = "Solid Queue は Rails 8 のデフォルトのバックグラウンドジョブキューです。"
  # published_at を設定しない → 下書き
end

puts "サンプル投稿を作成しました。"
