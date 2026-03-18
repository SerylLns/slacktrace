class CreateSlackSyncStates < ActiveRecord::Migration[8.1]
  def change
    create_table :slack_sync_states do |t|
      t.string :channel_id, null: false
      t.datetime :last_sync_at

      t.timestamps
    end

    add_index :slack_sync_states, :channel_id, unique: true
  end
end
