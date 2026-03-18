module Slack
  # Utilisé pour le backfill initial et le rattrapage.
  # En production, les nouveaux messages/réactions arrivent via SlackEventProcessorJob.
  class PollerService
    def initialize(channel_id: nil, client: Slack::Client.new)
      @channel_id   = channel_id || Setting.get("slack_channel_id") || ENV["SLACK_CHANNEL_ID"]
      @client       = client
      @reaction_service = Slack::ReactionService.new(client: @client)
      @user_resolver    = Slack::UserResolverService.new(client: @client)
    end

    def call
      sync_state = SlackSyncState.find_or_create_by!(channel_id: @channel_id)
      oldest = sync_state.last_sync_at || 15.days.ago

      fetch_and_upsert_messages(oldest)
      sync_replies_and_attachments
      sync_state.update!(last_sync_at: Time.current)
    end

    # Resync les réactions de tous les tickets ouverts (rattrapage si events manqués)
    def sync_reactions
      Ticket.where(status: [:open, :in_progress, :pending_info], channel: @channel_id).find_each do |ticket|
        @reaction_service.process(ticket)
      end
    end

    private

    def fetch_and_upsert_messages(oldest)
      response = @client.conversations_history(channel: @channel_id, oldest: oldest)
      messages = response["messages"] || []

      messages.each do |msg|
        next if msg["subtype"].present?

        ticket = Ticket.find_or_initialize_by(slack_ts: msg["ts"])
        next unless ticket.new_record?

        resolved_name = @user_resolver.resolve(msg["user"])

        text = msg["text"]

        ticket.assign_attributes(
          channel:   @channel_id,
          user_id:   msg["user"],
          user_name: resolved_name || msg["user"],
          text:      text,
          status:    :open,
          priority:  PriorityDetectorService.detect(text)
        )
        ticket.save!

        sync_files(ticket, msg["files"]) if msg["files"].present?

        ticket.events.create!(
          event_type: "created",
          actor:      msg["user"],
          details:    { source: "slack_poll" }
        )
      end
    end

    def sync_replies_and_attachments
      Ticket.where(channel: @channel_id)
            .where.not(status: :resolved)
            .find_each do |ticket|
        sync_ticket_replies(ticket)
      rescue Slack::ApiError => e
        Rails.logger.warn("PollerService replies error for #{ticket.slack_ts}: #{e.message}")
      end
    end

    def sync_ticket_replies(ticket)
      response = @client.conversations_replies(channel: ticket.channel, ts: ticket.slack_ts)
      messages = response["messages"] || []

      messages.each do |msg|
        next if msg["ts"] == ticket.slack_ts
        next if ticket.comments.exists?(slack_ts: msg["ts"])

        resolved_name = @user_resolver.resolve(msg["user"])

        ticket.comments.create!(
          slack_ts:      msg["ts"],
          slack_user_id: msg["user"],
          user_name:     resolved_name || msg["user"],
          text:          msg["text"]
        )

        sync_files(ticket, msg["files"]) if msg["files"].present?
      end
    end

    def sync_files(ticket, files)
      files.each do |file|
        next if ticket.attachments.exists?(file_url: file["url_private"])

        ticket.attachments.create!(
          file_url:  file["url_private"],
          file_type: file["mimetype"],
          file_name: file["name"],
          thumb_url: file["thumb_360"] || file["thumb_80"]
        )
      end
    end
  end
end
