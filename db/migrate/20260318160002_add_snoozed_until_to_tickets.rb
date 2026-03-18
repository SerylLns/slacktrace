class AddSnoozedUntilToTickets < ActiveRecord::Migration[8.1]
  def change
    add_column :tickets, :snoozed_until, :datetime
  end
end
