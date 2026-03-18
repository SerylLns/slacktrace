class DashboardController < ApplicationController
  def show
    @stats = TicketStatsService.new.call
  end
end
