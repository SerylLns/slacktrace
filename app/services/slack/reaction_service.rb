module Slack
  class ReactionService
    EMOJI_STATUS_MAP = {
      "eyes" => :in_progress,
      "white_check_mark" => :resolved,
      "arrows_counterclockwise" => :open,
      "no_entry_sign" => :ignored,
      "mag" => :pending_info
    }.freeze

    PRIORITY_ORDER = { open: 0, in_progress: 1, pending_info: 2, ignored: 3, resolved: 4 }.freeze

    def initialize(client: Slack::Client.new)
      @client = client
    end

    def process(ticket)
      response = @client.reactions_get(channel: ticket.channel, timestamp: ticket.slack_ts)
      reactions = response.dig("message", "reactions") || []

      new_status = determine_status(reactions)
      return unless new_status && new_status != ticket.status

      actor = find_actor(reactions, new_status)
      old_status = ticket.status

      ticket.update!(
        status: new_status,
        assigned_to: (new_status == "in_progress" ? actor : ticket.assigned_to),
        resolved_at: (new_status == "resolved" ? Time.current : nil)
      )

      ticket.events.create!(
        event_type: "status_change",
        actor: actor,
        details: { from: old_status, to: new_status }
      )
    rescue Slack::ApiError => e
      Rails.logger.warn("ReactionService error for ticket #{ticket.slack_ts}: #{e.message}")
    end

    private

    def determine_status(reactions)
      matched = reactions
        .select { |r| EMOJI_STATUS_MAP.key?(r["name"]) }
        .map { |r| EMOJI_STATUS_MAP[r["name"]] }

      return nil if matched.empty?

      matched.max_by { |s| PRIORITY_ORDER[s] }
    end

    def find_actor(reactions, status)
      emoji = EMOJI_STATUS_MAP.key(status)
      reaction = reactions.find { |r| r["name"] == emoji }
      reaction&.dig("users")&.last
    end
  end
end
