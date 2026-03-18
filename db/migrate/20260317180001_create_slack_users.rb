class CreateSlackUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :slack_users do |t|
      t.string :slack_user_id, null: false
      t.string :display_name
      t.string :avatar_url

      t.timestamps
    end

    add_index :slack_users, :slack_user_id, unique: true
  end
end
