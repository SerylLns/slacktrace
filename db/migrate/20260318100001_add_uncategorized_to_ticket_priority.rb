class AddUncategorizedToTicketPriority < ActiveRecord::Migration[8.1]
  def change
    change_column_default :tickets, :priority, from: 1, to: 3
  end
end
