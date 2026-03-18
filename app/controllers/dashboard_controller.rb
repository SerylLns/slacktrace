class DashboardController < ApplicationController
  def show
    @stats      = TicketStatsService.new.call
    @my_tickets = Ticket.not_snoozed
                        .where(assigned_to: current_user.name)
                        .where.not(status: [:resolved, :ignored])
                        .default_order
                        .limit(5)
  end
end
