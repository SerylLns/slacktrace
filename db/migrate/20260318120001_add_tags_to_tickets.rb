class AddTagsToTickets < ActiveRecord::Migration[8.1]
  def change
    add_column :tickets, :tags, :string, array: true, default: []
    add_index :tickets, :tags, using: :gin
  end
end
