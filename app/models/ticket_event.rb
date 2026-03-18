class TicketEvent < ApplicationRecord
  belongs_to :ticket

  validates :event_type, presence: true
end
