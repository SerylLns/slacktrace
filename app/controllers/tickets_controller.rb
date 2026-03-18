class TicketsController < ApplicationController
  include Pagy::Method

  before_action :set_ticket, only: [:show, :resolve, :assign, :delegate, :reopen, :pending_info, :reply, :update_tags, :update_priority, :snooze]
  before_action only: [:resolve, :assign, :delegate, :reopen, :pending_info, :reply, :update_tags, :update_priority, :snooze] do
    require_role(:admin, :agent)
  end

  def index
    @status = params.key?(:status) ? params[:status].presence : "open"

    if @status == "snoozed"
      tickets = Ticket.snoozed.default_order
    else
      tickets = Ticket.not_snoozed.default_order
      tickets = tickets.by_status(@status) if @status.present?
    end
    tickets = tickets.by_priority(params[:priority]) if params[:priority].present?
    tickets = tickets.by_agent(params[:agent])       if params[:agent].present?
    tickets = tickets.by_channel(params[:channel])   if params[:channel].present?
    tickets = tickets.by_tag(params[:tag])           if params[:tag].present?
    tickets = tickets.search_with_tags(params[:q])   if params[:q].present?

    @pagy, @tickets = pagy(tickets, limit: 20)

    user_ids = @tickets.pluck(:user_id).compact.uniq
    @slack_users_cache = SlackUser.where(slack_user_id: user_ids)
                                  .pluck(:slack_user_id, :display_name)
                                  .to_h

    @users    = User.order(:name)
    @channels = Ticket.where.not(channel_name: nil).distinct.pluck(:channel, :channel_name)
                      .map { |id, name| [name, id] }.sort
  end

  def search
    q = params[:q].to_s.strip
    @tickets = q.length >= 2 ? Ticket.search_with_tags(q).limit(8) : []
    render json: @tickets.map { |t|
      {
        id:           t.id,
        url:          ticket_path(t),
        user_name:    t.user_name,
        text:         t.text&.truncate(80),
        status:       t.status,
        priority:     t.priority,
        channel_name: t.channel_name,
        client:       t.client,
        assigned_to:  t.assigned_to,
        tags:         t.tags
      }
    }
  end

  def board
    @users_with_tickets = User.order(:name).map do |user|
      tickets = Ticket.where(assigned_to: user.name)
                      .where.not(status: [:resolved, :ignored])
                      .not_snoozed
                      .default_order
      [user, tickets]
    end.select { |_, tickets| tickets.any? }

    unassigned = Ticket.where(assigned_to: nil)
                       .where.not(status: [:resolved, :ignored])
                       .not_snoozed
                       .default_order
    @unassigned = unassigned
    @all_users  = User.order(:name)
  end

  def show
    @events   = @ticket.events.order(created_at: :desc)
    @users    = User.order(:name)
    @markdown = build_markdown(@ticket)

    ordered_ids = Ticket.not_snoozed.default_order.pluck(:id)
    idx = ordered_ids.index(@ticket.id)
    @prev_ticket_id = ordered_ids[idx - 1] if idx && idx > 0
    @next_ticket_id = ordered_ids[idx + 1] if idx
  end

  def resolve
    client = Slack::Client.new
    clean_status_reactions(client, except: "white_check_mark")
    client.reactions_add(channel: @ticket.channel, timestamp: @ticket.slack_ts, name: "white_check_mark")
    client.chat_post_message(channel: @ticket.channel, text: "✅ Résolu par *#{current_user.name}*", thread_ts: @ticket.slack_ts)

    @ticket.update!(status: :resolved, resolved_at: Time.current)
    @ticket.events.create!(event_type: "status_change", actor: current_user.name,
                           details: { from: @ticket.status_before_last_save, to: "resolved" })
    redirect_back(fallback_location: ticket_path(@ticket), notice: "Ticket résolu.")
  rescue Slack::ApiError => e
    redirect_back(fallback_location: ticket_path(@ticket), alert: "Erreur Slack : #{e.message}")
  end

  def assign
    client = Slack::Client.new
    clean_status_reactions(client, except: "eyes")
    client.reactions_add(channel: @ticket.channel, timestamp: @ticket.slack_ts, name: "eyes")
    client.chat_post_message(channel: @ticket.channel, text: "👀 Pris en charge par *#{current_user.name}*", thread_ts: @ticket.slack_ts)

    @ticket.update!(status: :in_progress, assigned_to: current_user.name)
    @ticket.events.create!(event_type: "status_change", actor: current_user.name,
                           details: { from: @ticket.status_before_last_save, to: "in_progress" })
    redirect_to ticket_path(@ticket), notice: "Ticket assigné."
  rescue Slack::ApiError => e
    redirect_to ticket_path(@ticket), alert: "Erreur Slack : #{e.message}"
  end

  def delegate
    agent_name = params[:agent_name]
    return redirect_to ticket_path(@ticket), alert: "Agent requis." if agent_name.blank?

    client = Slack::Client.new
    clean_status_reactions(client, except: "eyes")
    client.reactions_add(channel: @ticket.channel, timestamp: @ticket.slack_ts, name: "eyes")
    client.chat_post_message(channel: @ticket.channel, text: "👀 Assigné à *#{agent_name}* par #{current_user.name}", thread_ts: @ticket.slack_ts)

    @ticket.update!(status: :in_progress, assigned_to: agent_name)
    @ticket.events.create!(event_type: "status_change", actor: current_user.name,
                           details: { from: @ticket.status_before_last_save, to: "in_progress" })
    redirect_to ticket_path(@ticket), notice: "Ticket assigné à #{agent_name}."
  rescue Slack::ApiError => e
    redirect_to ticket_path(@ticket), alert: "Erreur Slack : #{e.message}"
  end

  def pending_info
    mention = @ticket.user_id.present? ? "<@#{@ticket.user_id}> " : ""
    message = params[:message].presence || "#{mention}🔍 Pouvez-vous nous donner plus d'informations ?"

    client = Slack::Client.new
    clean_status_reactions(client, except: "mag")
    client.reactions_add(channel: @ticket.channel, timestamp: @ticket.slack_ts, name: "mag")
    client.chat_post_message(channel: @ticket.channel, text: "#{message} — *#{current_user.name}*", thread_ts: @ticket.slack_ts)

    @ticket.update!(status: :pending_info)
    @ticket.events.create!(event_type: "status_change", actor: current_user.name,
                           details: { from: @ticket.status_before_last_save, to: "pending_info" })
    redirect_to ticket_path(@ticket), notice: "En attente d'informations."
  rescue Slack::ApiError => e
    redirect_to ticket_path(@ticket), alert: "Erreur Slack : #{e.message}"
  end

  def update_priority
    @ticket.update!(priority: params[:priority])
    redirect_to ticket_path(@ticket), notice: "Priorité mise à jour."
  end

  def update_tags
    tags = params[:tags].to_s.split(",").map(&:strip).map(&:downcase).reject(&:blank?).uniq.first(10)
    @ticket.update!(tags: tags)
    redirect_to ticket_path(@ticket), notice: "Tags mis à jour."
  end

  def reply
    text = params[:text].to_s.strip
    return redirect_to ticket_path(@ticket), alert: "Message vide." if text.blank?

    internal = params[:internal] == "true"

    unless internal
      formatted = "💬 *#{current_user.name}* : #{text}"
      client = Slack::Client.new
      client.chat_post_message(channel: @ticket.channel, text: formatted, thread_ts: @ticket.slack_ts)
    end

    @ticket.comments.create!(
      slack_user_id: nil,
      user_name:     current_user.name,
      text:          text,
      internal:      internal
    )

    # Si pending_info → repasse en in_progress
    if @ticket.pending_info?
      @ticket.update!(status: :in_progress)
      @ticket.events.create!(event_type: "status_change", actor: current_user.name,
                             details: { from: "pending_info", to: "in_progress" })
    end

    redirect_back(fallback_location: ticket_path(@ticket), notice: "Réponse envoyée.")
  rescue Slack::ApiError => e
    redirect_back(fallback_location: ticket_path(@ticket), alert: "Erreur Slack : #{e.message}")
  end

  def snooze
    until_time = case params[:duration]
                 when "now"         then nil
                 when "1h"         then 1.hour.from_now
                 when "4h"         then 4.hours.from_now
                 when "tomorrow"   then Date.tomorrow.beginning_of_day + 9.hours
                 when "next_monday"
                   days_until_monday = (1 - Date.today.wday) % 7
                   days_until_monday = 7 if days_until_monday == 0
                   Date.today.beginning_of_day + days_until_monday.days + 9.hours
                 else              Time.zone.parse(params[:duration].to_s) rescue 4.hours.from_now
                 end

    @ticket.update!(snoozed_until: until_time)
    if until_time.nil?
      @ticket.events.create!(event_type: "snooze_cancelled", actor: current_user.name, details: {})
      redirect_to ticket_path(@ticket), notice: "⏰ Ticket réveillé."
    else
      @ticket.events.create!(event_type: "snoozed", actor: current_user.name,
                             details: { until: until_time.strftime("%d/%m à %H:%M") })
      redirect_to ticket_path(@ticket), notice: "💤 Ticket en veille jusqu'au #{until_time.strftime("%d/%m à %H:%M")}."
    end
  end

  def reopen
    client = Slack::Client.new
    clean_status_reactions(client, except: "arrows_counterclockwise")
    client.reactions_add(channel: @ticket.channel, timestamp: @ticket.slack_ts, name: "arrows_counterclockwise")
    client.chat_post_message(channel: @ticket.channel, text: "🔄 Réouvert par *#{current_user.name}*", thread_ts: @ticket.slack_ts)

    @ticket.update!(status: :open, resolved_at: nil)
    @ticket.events.create!(event_type: "status_change", actor: current_user.name,
                           details: { from: @ticket.status_before_last_save, to: "open" })
    redirect_to ticket_path(@ticket), notice: "Ticket réouvert."
  rescue Slack::ApiError => e
    redirect_to ticket_path(@ticket), alert: "Erreur Slack : #{e.message}"
  end

  private

  def set_ticket
    @ticket = Ticket.find(params[:id])
  end

  def build_markdown(ticket)
    lines = []
    lines << "# Ticket ##{ticket.id} — #{ticket.display_user_name}"
    lines << ""
    meta = ["**Statut** : #{ticket.status.humanize}", "**Priorité** : #{ticket.priority.humanize}"]
    meta << "**Canal** : ##{ticket.channel_name}" if ticket.channel_name.present?
    meta << "**Client** : #{ticket.client}"        if ticket.client.present?
    meta << "**Assigné à** : #{ticket.assigned_to}" if ticket.assigned_to.present?
    meta << "**Créé** : #{ticket.created_at.strftime("%d/%m/%Y %H:%M")}"
    meta << "**Tags** : #{ticket.tags.join(", ")}" if ticket.tags.any?
    lines << meta.join(" · ")
    lines << ""
    lines << "## Message"
    lines << ticket.text.to_s
    comments = ticket.comments.order(:created_at)
    if comments.any?
      lines << ""
      lines << "## Thread"
      comments.each do |c|
        prefix = c.internal? ? "[NOTE INTERNE] " : ""
        lines << "- **#{c.user_name}** : #{prefix}#{c.text}"
      end
    end
    lines << ""
    lines << "---"
    lines << "*Exporté depuis SlackTrace — #{Time.current.strftime("%d/%m/%Y %H:%M")}*"
    lines.join("\n")
  end

  STATUS_EMOJIS = %w[eyes white_check_mark arrows_counterclockwise no_entry_sign mag].freeze

  def clean_status_reactions(client, except: nil)
    STATUS_EMOJIS.each do |emoji|
      next if emoji == except
      client.reactions_remove(channel: @ticket.channel, timestamp: @ticket.slack_ts, name: emoji)
    rescue Slack::ApiError
      # La réaction n'existait pas, on ignore
    end
  end
end
