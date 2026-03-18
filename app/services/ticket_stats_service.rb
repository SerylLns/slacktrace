class TicketStatsService
  def call
    {
      counts: status_counts,
      daily_volume: daily_volume,
      by_agent: by_agent,
      recent_tickets: Ticket.recent.limit(10),
      avg_resolution_time: avg_resolution_time
    }
  end

  private

  def status_counts
    {
      open: Ticket.open.count,
      in_progress: Ticket.in_progress.count,
      pending_info: Ticket.pending_info.count,
      resolved: Ticket.resolved.count,
      ignored: Ticket.ignored.count,
      total: Ticket.count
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

  def avg_resolution_time
    resolved = Ticket.resolved.where.not(resolved_at: nil)
    return nil if resolved.empty?

    total_hours = resolved.sum { |t| (t.resolved_at - t.created_at) / 1.hour }
    (total_hours / resolved.count).round(1)
  end
end
