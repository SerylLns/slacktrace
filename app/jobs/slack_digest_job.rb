class SlackDigestJob < ApplicationJob
  queue_as :default

  def perform
    Slack::DigestService.new.call
  rescue Slack::TokenExpiredError => e
    Rails.logger.error("SlackDigestJob: #{e.message}")
  end
end
