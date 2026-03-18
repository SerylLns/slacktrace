class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.string :password_digest, null: false
      t.integer :role, default: 2, null: false
      t.string :slack_user_id

      t.timestamps
    end

    add_index :users, :email, unique: true
  end
end
