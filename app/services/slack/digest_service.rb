module Slack
  class DigestService
    def initialize(channel_id: nil, client: Slack::Client.new)
      @channel_id = channel_id || Setting.get("slack_channel_id") || ENV["SLACK_CHANNEL_ID"]
      @client = client
    end

    def call
      text = build_digest
      @client.chat_post_message(channel: @channel_id, text: text)
    end

    private

    def build_digest
      open_count = Ticket.open.count
      in_progress_count = Ticket.in_progress.count
      pending_info_count = Ticket.pending_info.count
      resolved_yesterday = Ticket.resolved.where(resolved_at: 1.day.ago.all_day).count
      new_yesterday = Ticket.where(created_at: 1.day.ago.all_day).count

      lines = []
      lines << "📊 *Résumé quotidien SlackTrace*"
      lines << ""
      lines << "📬 Ouverts : *#{open_count}*"
      lines << "👀 En cours : *#{in_progress_count}*"
      lines << "🔍 En attente d'info : *#{pending_info_count}*"
      lines << "✅ Résolus hier : *#{resolved_yesterday}*"
      lines << "🆕 Nouveaux hier : *#{new_yesterday}*"
      lines << ""
      lines << "Total tickets : *#{Ticket.count}*"

      lines.join("\n")
    end
  end
end
