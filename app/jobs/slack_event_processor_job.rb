class SlackEventProcessorJob < ApplicationJob
  queue_as :default

  def perform(payload)
    event = payload["event"]
    return unless event

    case event["type"]
    when "reaction_added", "reaction_removed"
      handle_reaction(event)
    when "message"
      handle_message(event)
    end
  end

  private

  def handle_reaction(event)
    return unless event.dig("item", "type") == "message"
    return if event["user"] == event.dig("authorizations", 0, "user_id")  # ignore réactions du bot lui-même

    ticket = Ticket.find_by(
      slack_ts: event.dig("item", "ts"),
      channel:  event.dig("item", "channel")
    )
    return unless ticket

    Slack::ReactionService.new.process(ticket)
  end

  def handle_message(event)
    return if event["subtype"].present? && event["subtype"] != "file_share"
    return if event["bot_id"].present?
    return unless event["channel_type"] == "channel"  # ignorer DMs et groupes privés

    # Reply dans un thread → commentaire
    if event["thread_ts"].present? && event["thread_ts"] != event["ts"]
      handle_thread_reply(event)
      return
    end

    ticket = Ticket.find_or_initialize_by(slack_ts: event["ts"])
    return unless ticket.new_record?

    client        = Slack::Client.new
    user_resolver = Slack::UserResolverService.new(client: client)
    resolved_name = user_resolver.resolve(event["user"])
    channel_name  = resolve_channel_name(client, event["channel"])

    text = event["text"]

    ticket.assign_attributes(
      channel:      event["channel"],
      channel_name: channel_name,
      user_id:      event["user"],
      user_name:    resolved_name || event["user"],
      text:         text,
      status:       :open,
      priority:     PriorityDetectorService.detect(text),
      client:       Ticket.extract_client(text)
    )
    ticket.save!

    ticket.events.create!(
      event_type: "created",
      actor:      event["user"],
      details:    { source: "slack_events" }
    )

    sync_files(ticket, event["files"]) if event["files"].present?

    TagTicketJob.perform_later(ticket.id)

    Turbo::StreamsChannel.broadcast_prepend_to(
      "tickets",
      target:  "ticket_notifications",
      partial: "tickets/notification",
      locals:  { ticket: ticket }
    )
  end

  def handle_thread_reply(event)
    # Ignorer les messages du bot (nos propres messages "Résolu par...", "Pris en charge par...")
    bot_user_id = event.dig("authorizations", 0, "user_id")
    return if event["user"] == bot_user_id
    return if event["bot_id"].present?

    ticket = Ticket.find_by(slack_ts: event["thread_ts"], channel: event["channel"])
    return unless ticket
    return if ticket.comments.exists?(slack_ts: event["ts"])

    client        = Slack::Client.new
    user_resolver = Slack::UserResolverService.new(client: client)
    resolved_name = user_resolver.resolve(event["user"])

    ticket.comments.create!(
      slack_ts:      event["ts"],
      slack_user_id: event["user"],
      user_name:     resolved_name || event["user"],
      text:          event["text"]
    )

    # Si le requester original répond alors que le ticket est en pending_info → repasse en in_progress
    if ticket.pending_info? && event["user"] == ticket.user_id
      ticket.update!(status: :in_progress)
      ticket.events.create!(
        event_type: "status_change",
        actor:      resolved_name || event["user"],
        details:    { from: "pending_info", to: "in_progress", reason: "requester_replied" }
      )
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

  def resolve_channel_name(client, channel_id)
    cache_key = "channel_name_#{channel_id}"
    cached = Setting.get(cache_key)
    return cached if cached.present?

    response = client.conversations_info(channel: channel_id)
    name = response.dig("channel", "name")
    Setting.set(cache_key, name) if name.present?
    name
  rescue Slack::ApiError => e
    Rails.logger.warn("resolve_channel_name failed for #{channel_id}: #{e.message}")
    nil
  end
end
