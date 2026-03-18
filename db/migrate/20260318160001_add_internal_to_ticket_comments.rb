class AddInternalToTicketComments < ActiveRecord::Migration[8.1]
  def change
    add_column :ticket_comments, :internal, :boolean, default: false, null: false
  end
end
