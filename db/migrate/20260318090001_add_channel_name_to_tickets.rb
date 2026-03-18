class AddChannelNameToTickets < ActiveRecord::Migration[8.1]
  def change
    add_column :tickets, :channel_name, :string
  end
end
