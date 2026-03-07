class CreateComments < ActiveRecord::Migration[8.1]
  def change
    create_table :comments do |t|
      t.text       :body,   null: false
      t.references :post,   null: false, foreign_key: true
      t.references :author, null: false, foreign_key: { to_table: :users }

      t.timestamps null: false
    end

    add_index :comments, [ :post_id, :created_at ]
  end
end
