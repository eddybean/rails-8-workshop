class Post < ApplicationRecord
  belongs_to :author, class_name: "User"
  has_many   :comments, dependent: :destroy

  validates :title, presence: true, length: { minimum: 3, maximum: 200 }
  validates :body,  presence: true, length: { minimum: 10 }

  scope :published, -> { where.not(published_at: nil).where("published_at <= ?", Time.current) }
  scope :draft,     -> { where(published_at: nil) }
  scope :recent,    -> { order(created_at: :desc) }
  scope :by_author, ->(author) { where(author: author) }

  def published?
    published_at.present? && published_at <= Time.current
  end

  def draft?
    !published?
  end
end
