class DashboardController < ApplicationController
  def show
    @stats      = TicketStatsService.new.call
    @sla_breached = Ticket.sla_breached.default_order.limit(10)
    @my_tickets = Ticket.not_snoozed
                        .where(assigned_to: current_user.name)
                        .where.not(status: [:resolved, :ignored])
                        .default_order
                        .limit(5)
  end
end
