class TicketStatsService
  def call
    {
      counts:              status_counts,
      daily_volume:        daily_volume,
      by_agent:            by_agent,
      recent_tickets:      Ticket.recent.limit(10),
      avg_resolution_time: avg_resolution_time,
      top_tags:            top_tags,
      tag_trends:          tag_trends,
      recurring_unresolved: recurring_unresolved
    }
  end

  private

  def status_counts
    {
      open:         Ticket.open.count,
      in_progress:  Ticket.in_progress.count,
      pending_info: Ticket.pending_info.count,
      resolved:     Ticket.resolved.count,
      ignored:      Ticket.ignored.count,
      total:        Ticket.count
    }
  end

  def daily_volume
    Ticket.where("created_at >= ?", 30.days.ago)
          .group_by_day(:created_at)
          .count
  end

  def by_agent
    Ticket.where.not(assigned_to: nil)
          .group(:assigned_to)
          .count
  end

  # Tags trop génériques pour les stats — ne disent pas QUELLE zone est fragile
  STATS_EXCLUDED_TAGS = %w[bug regression crash timeout error front back api ui ux].freeze

  def top_tags
    Ticket.where.not(tags: [])
          .where("cardinality(tags) > 0")
          .pluck(:tags)
          .flatten
          .reject { |t| STATS_EXCLUDED_TAGS.include?(t) }
          .tally
          .sort_by { |_, count| -count }
          .first(15)
  end

  def avg_resolution_time
    resolved = Ticket.resolved.where.not(resolved_at: nil)
    return nil if resolved.empty?

    total_hours = resolved.sum { |t| (t.resolved_at - t.created_at) / 1.hour }
    (total_hours / resolved.count).round(1)
  end

  # Top 6 tags + volume par jour sur 30 jours → séries pour line_chart
  def tag_trends
    top = top_tags.first(6).map(&:first)
    return [] if top.empty?

    tickets = Ticket.where("created_at >= ?", 30.days.ago)
                    .where("cardinality(tags) > 0")
                    .pluck(:created_at, :tags)

    top.map do |tag|
      daily = tickets
        .select { |_, tags| tags.include?(tag) && !STATS_EXCLUDED_TAGS.include?(tag) }
        .group_by { |created_at, _| created_at.to_date }
        .transform_values(&:count)

      # Remplir les jours sans tickets avec 0
      data = (30.days.ago.to_date..Date.today).each_with_object({}) do |date, h|
        h[date.to_s] = daily[date] || 0
      end

      { name: tag, data: data }
    end
  end

  # Tags avec le plus de tickets non résolus
  def recurring_unresolved
    Ticket.where.not(status: [:resolved, :ignored])
          .where("cardinality(tags) > 0")
          .pluck(:tags, :status, :priority)
          .flat_map { |tags, status, priority| tags.map { |t| { tag: t, status: status, priority: priority } } }
          .reject { |t| STATS_EXCLUDED_TAGS.include?(t[:tag]) }
          .group_by { |t| t[:tag] }
          .transform_values do |entries|
            {
              count:    entries.size,
              high:     entries.count { |e| e[:priority] == 2 },
              pending:  entries.count { |e| e[:status] == "pending_info" }
            }
          end
          .sort_by { |_, v| -v[:count] }
          .first(8)
  end
end
