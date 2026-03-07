require "test_helper"

class PostPublishedNotificationJobTest < ActiveJob::TestCase
  test "投稿 ID を受け取ってジョブが実行できる" do
    post = posts(:published_post)

    # ジョブが実行されても例外が起きないことを確認
    assert_nothing_raised do
      PostPublishedNotificationJob.perform_now(post.id)
    end
  end

  test "存在しない投稿 ID では ActiveRecord::RecordNotFound が発生する" do
    assert_raises(ActiveRecord::RecordNotFound) do
      PostPublishedNotificationJob.perform_now(0)
    end
  end

  test "コントローラーからエンキューできる" do
    post = posts(:published_post)

    assert_enqueued_with(job: PostPublishedNotificationJob, args: [ post.id ]) do
      PostPublishedNotificationJob.perform_later(post.id)
    end
  end
end
