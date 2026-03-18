class CreateTicketComments < ActiveRecord::Migration[8.1]
  def change
    create_table :ticket_comments do |t|
      t.references :ticket, null: false, foreign_key: true
      t.string :slack_user_id
      t.string :user_name
      t.text :text
      t.string :slack_ts

      t.timestamps
    end
  end
end
