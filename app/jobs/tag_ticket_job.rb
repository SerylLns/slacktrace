class TagTicketJob < ApplicationJob
  queue_as :default

  def perform(ticket_id)
    ticket = Ticket.find_by(id: ticket_id)
    return unless ticket&.text.present?
    return if ticket.tags.any?  # déjà taggué

    tags = Gemini::TaggerService.new.tag(ticket)
    ticket.update!(tags: tags) if tags.any?
  rescue => e
    Rails.logger.error("TagTicketJob failed for #{ticket_id}: #{e.message}")
  end
end
