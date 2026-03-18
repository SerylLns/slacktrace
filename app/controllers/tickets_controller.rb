class TicketsController < ApplicationController
  include Pagy::Method

  before_action :set_ticket, only: [:show, :resolve, :assign, :delegate, :reopen, :pending_info, :reply, :update_tags, :update_priority]

  def index
    @status = params.key?(:status) ? params[:status].presence : "open"

    tickets = Ticket.default_order
    tickets = tickets.by_status(@status)             if @status.present?
    tickets = tickets.by_priority(params[:priority]) if params[:priority].present?
    tickets = tickets.by_agent(params[:agent])       if params[:agent].present?
    tickets = tickets.by_channel(params[:channel])   if params[:channel].present?
    tickets = tickets.by_tag(params[:tag])           if params[:tag].present?
    tickets = tickets.search_with_tags(params[:q])   if params[:q].present?

    @pagy, @tickets = pagy(tickets, limit: 20)

    user_ids = @tickets.map(&:user_id).compact.uniq
    @slack_users_cache = SlackUser.where(slack_user_id: user_ids)
                                  .index_by(&:slack_user_id)
                                  .transform_values(&:display_name)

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
        tags:         t.tags
      }
    }
  end

  def board
    @users_with_tickets = User.order(:name).map do |user|
      tickets = Ticket.where(assigned_to: user.name)
                      .where.not(status: [:resolved, :ignored])
                      .default_order
      [user, tickets]
    end.select { |_, tickets| tickets.any? }

    unassigned = Ticket.where(assigned_to: nil)
                       .where.not(status: [:resolved, :ignored])
                       .default_order
    @unassigned = unassigned
  end

  def show
    @events = @ticket.events.order(created_at: :desc)
    @users  = User.order(:name)
  end

  def resolve
    client = Slack::Client.new
    clean_status_reactions(client, except: "white_check_mark")
    client.reactions_add(channel: @ticket.channel, timestamp: @ticket.slack_ts, name: "white_check_mark")
    client.chat_post_message(channel: @ticket.channel, text: "✅ Résolu par *#{current_user.name}*", thread_ts: @ticket.slack_ts)

    @ticket.update!(status: :resolved, resolved_at: Time.current)
    @ticket.events.create!(event_type: "status_change", actor: current_user.name,
                           details: { from: @ticket.status_before_last_save, to: "resolved" })
    redirect_to ticket_path(@ticket), notice: "Ticket résolu."
  rescue Slack::ApiError => e
    redirect_to ticket_path(@ticket), alert: "Erreur Slack : #{e.message}"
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

    formatted = "💬 *#{current_user.name}* : #{text}"

    client = Slack::Client.new
    client.chat_post_message(channel: @ticket.channel, text: formatted, thread_ts: @ticket.slack_ts)

    @ticket.comments.create!(
      slack_user_id: nil,
      user_name:     current_user.name,
      text:          text
    )

    # Si pending_info → repasse en in_progress
    if @ticket.pending_info?
      @ticket.update!(status: :in_progress)
      @ticket.events.create!(event_type: "status_change", actor: current_user.name,
                             details: { from: "pending_info", to: "in_progress" })
    end

    redirect_to ticket_path(@ticket), notice: "Réponse envoyée."
  rescue Slack::ApiError => e
    redirect_to ticket_path(@ticket), alert: "Erreur Slack : #{e.message}"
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
