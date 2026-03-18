class AddClientToTickets < ActiveRecord::Migration[8.1]
  def change
    add_column :tickets, :client, :string
    add_index :tickets, :client
  end
end
