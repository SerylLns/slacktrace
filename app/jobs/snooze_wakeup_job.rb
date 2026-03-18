class SnoozeWakeupJob < ApplicationJob
  queue_as :default

  def perform
    Ticket.where("snoozed_until <= ? AND snoozed_until IS NOT NULL", Time.current).find_each do |ticket|
      ticket.update!(snoozed_until: nil)
      ticket.events.create!(event_type: "snooze_expired", actor: "system", details: {})

      recipients = if ticket.assigned_to.present?
        User.where(name: ticket.assigned_to)
      else
        User.where(role: :admin)
      end

      recipients.each do |user|
        TicketMailer.snooze_reminder(ticket, user).deliver_later
      end
    end
  end
end
