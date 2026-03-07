class Comment < ApplicationRecord
  belongs_to :post
  belongs_to :author, class_name: "User"

  validates :body, presence: true, length: { minimum: 2, maximum: 2000 }

  scope :recent, -> { order(created_at: :asc) }
end
