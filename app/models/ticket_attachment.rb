class TicketAttachment < ApplicationRecord
  belongs_to :ticket

  validates :file_url, presence: true
end
