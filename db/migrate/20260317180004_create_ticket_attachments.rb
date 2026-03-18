class CreateTicketAttachments < ActiveRecord::Migration[8.1]
  def change
    create_table :ticket_attachments do |t|
      t.references :ticket, null: false, foreign_key: true
      t.string :file_url, null: false
      t.string :file_type
      t.string :file_name
      t.string :thumb_url

      t.timestamps
    end
  end
end
