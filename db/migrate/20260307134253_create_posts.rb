class CreatePosts < ActiveRecord::Migration[8.1]
  def change
    create_table :posts do |t|
      t.string     :title,        null: false
      t.text       :body,         null: false
      t.datetime   :published_at
      t.references :author,       null: false, foreign_key: { to_table: :users }

      t.timestamps null: false
    end

    add_index :posts, :published_at
    add_index :posts, [ :author_id, :created_at ]
  end
end
