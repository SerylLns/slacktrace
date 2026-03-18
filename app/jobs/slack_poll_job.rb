class SlackPollJob < ApplicationJob
  queue_as :default

  def perform
    Slack::PollerService.new.call
  rescue Slack::TokenExpiredError => e
    Rails.logger.error("SlackPollJob: #{e.message}")
  end
end
