class Ticket < ApplicationRecord
  include PgSearch::Model

  enum :status, { open: 0, in_progress: 1, resolved: 2, ignored: 3, pending_info: 4 }
  enum :priority, { low: 0, medium: 1, high: 2, uncategorized: 3 }

  has_many :events, class_name: "TicketEvent", dependent: :destroy
  has_many :comments, class_name: "TicketComment", dependent: :destroy
  has_many :attachments, class_name: "TicketAttachment", dependent: :destroy

  validates :slack_ts, presence: true, uniqueness: true
  validates :channel, presence: true

  pg_search_scope :search, against: [:text, :user_name],
    using: { tsearch: { prefix: true } }

  scope :search_with_tags, ->(q) {
    return none if q.blank?
    like = "%#{sanitize_sql_like(q)}%"
    sq   = sanitize_sql_for_conditions(["?", q])

    uq = connection.quote(q)  # valeur quotée pour le ORDER BY inline

    # Fuzzy trigram sans accents sur les champs textuels + exact sur tags
    fuzzy = where(
      "similarity(unaccent(tickets.text), unaccent(:q)) > 0.08
       OR similarity(unaccent(tickets.user_name), unaccent(:q)) > 0.15
       OR similarity(unaccent(COALESCE(tickets.client, '')), unaccent(:q)) > 0.2
       OR similarity(unaccent(COALESCE(tickets.assigned_to, '')), unaccent(:q)) > 0.2
       OR unaccent(array_to_string(tickets.tags, ' ')) ILIKE unaccent(:like)",
      q: q, like: like
    )

    # Trier par score de similarité décroissant
    fuzzy.order(
      Arel.sql(
        "GREATEST(
          similarity(unaccent(tickets.text), unaccent(#{uq})),
          similarity(unaccent(tickets.user_name), unaccent(#{uq})),
          similarity(unaccent(COALESCE(tickets.client, '')), unaccent(#{uq})),
          similarity(unaccent(COALESCE(tickets.assigned_to, '')), unaccent(#{uq}))
        ) DESC"
      )
    )
  }

  scope :by_status,   ->(status)   { where(status: status)         if status.present? }
  scope :by_priority, ->(priority) { where(priority: priority)     if priority.present? }
  scope :by_agent,    ->(agent)    { where(assigned_to: agent)     if agent.present? }
  scope :by_channel,  ->(channel)  { where(channel: channel)       if channel.present? }
  scope :by_tag,      ->(tag)      { where("? = ANY(tags)", tag)   if tag.present? }
  scope :by_client,   ->(client)   { where("client ILIKE ?", "%#{sanitize_sql_like(client)}%") if client.present? }

  # Extrait le client si le format est "PRIORITY - Client - Titre" ou "PRIORITY - Client : Titre"
  def self.extract_client(text)
    return nil if text.blank?
    match = text.match(/\A(?:HIGH|MED|LOW|MEDIUM|HIGHT|URGENT)[^\-]*[-–]\s*([^-–:\n]+?)(?:\s*[-–:])/i)
    match&.[](1)&.strip&.presence
  end
  scope :not_snoozed, -> { where("snoozed_until IS NULL OR snoozed_until <= ?", Time.current) }
  scope :snoozed,     -> { where("snoozed_until > ?", Time.current) }

  def snoozed?
    snoozed_until.present? && snoozed_until > Time.current
  end

  scope :recent, -> { order(created_at: :desc) }
  scope :default_order, -> {
    order(
      Arel.sql("CASE tickets.status WHEN 0 THEN 0 WHEN 1 THEN 1 WHEN 4 THEN 2 WHEN 3 THEN 3 WHEN 2 THEN 4 END"),
      created_at: :desc
    )
  }

  def display_user_name(slack_users_cache = nil)
    if slack_users_cache
      slack_users_cache[user_id]&.presence || user_name
    else
      SlackUser.find_by(slack_user_id: user_id)&.display_name.presence || user_name
    end
  end

  scope :sla_breached, -> {
    clauses = []
    binds   = []
    { high: Setting.get("sla_high_hours")&.to_i,
      medium: Setting.get("sla_medium_hours")&.to_i,
      low: Setting.get("sla_low_hours")&.to_i }.each do |priority_name, hours|
      next unless hours&.positive?
      clauses << "(priority = ? AND created_at < ?)"
      binds   << priorities[priority_name] << hours.hours.ago
    end
    return none if clauses.empty?
    where(clauses.join(" OR "), *binds).where.not(status: [:resolved, :ignored]).not_snoozed
  }

  def sla_hours
    hours = case priority
            when "high"   then Setting.get("sla_high_hours")&.to_i
            when "medium" then Setting.get("sla_medium_hours")&.to_i
            when "low"    then Setting.get("sla_low_hours")&.to_i
            end
    hours&.positive? ? hours : nil
  end

  def sla_breached?
    return false if resolved? || ignored?
    return false unless sla_hours
    created_at < sla_hours.hours.ago
  end

  def sla_remaining_hours
    return nil unless sla_hours
    return nil if resolved? || ignored?
    ((created_at + sla_hours.hours - Time.current) / 1.hour).round(1)
  end

  def slack_message_url
    workspace = Setting.get("slack_workspace") || ENV["SLACK_WORKSPACE"]
    return nil unless workspace.present?

    "https://#{workspace}.slack.com/archives/#{channel}/p#{slack_ts.delete('.')}"
  end
end
