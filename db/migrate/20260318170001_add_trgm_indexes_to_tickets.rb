class AddTrgmIndexesToTickets < ActiveRecord::Migration[8.1]
  def up
    enable_extension "pg_trgm"

    add_index :tickets, :text,      using: :gin, opclass: :gin_trgm_ops, name: "idx_tickets_text_trgm"
    add_index :tickets, :user_name, using: :gin, opclass: :gin_trgm_ops, name: "idx_tickets_user_name_trgm"
    add_index :tickets, :client,    using: :gin, opclass: :gin_trgm_ops, name: "idx_tickets_client_trgm"
    add_index :tickets, :assigned_to, using: :gin, opclass: :gin_trgm_ops, name: "idx_tickets_assigned_to_trgm"
  end

  def down
    remove_index :tickets, name: "idx_tickets_text_trgm"
    remove_index :tickets, name: "idx_tickets_user_name_trgm"
    remove_index :tickets, name: "idx_tickets_client_trgm"
    remove_index :tickets, name: "idx_tickets_assigned_to_trgm"
  end
end
