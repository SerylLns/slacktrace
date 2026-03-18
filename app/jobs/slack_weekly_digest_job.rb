class SlackWeeklyDigestJob < ApplicationJob
  queue_as :default

  def perform
    Slack::WeeklyDigestService.new.call
  rescue Slack::TokenExpiredError => e
    Rails.logger.error("SlackWeeklyDigestJob: #{e.message}")
  end
end
