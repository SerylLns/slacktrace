class TicketMailer < ApplicationMailer
  def snooze_reminder(ticket, user)
    @ticket = ticket
    @user   = user
    @ticket_url = ticket_url(ticket)
    mail(to: user.email, subject: "💤 Rappel : #{ticket.display_user_name} — ticket ##{ticket.id}")
  end
end
