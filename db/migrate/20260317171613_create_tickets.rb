class CreateTickets < ActiveRecord::Migration[8.1]
  def change
    create_table :tickets do |t|
      t.string :slack_ts, null: false
      t.string :channel, null: false
      t.string :user_id
      t.string :user_name
      t.text :text
      t.integer :status, default: 0, null: false
      t.string :assigned_to
      t.integer :priority, default: 1, null: false
      t.datetime :resolved_at

      t.timestamps
    end

    add_index :tickets, :slack_ts, unique: true
    add_index :tickets, :status
    add_index :tickets, :channel
  end
end
