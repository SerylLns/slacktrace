class TokenHealthCheckJob < ApplicationJob
  queue_as :default

  def perform
    client = Slack::Client.new
    client.auth_test
    Setting.set("slack_token_healthy", "true")
    Setting.set("slack_token_checked_at", Time.current.iso8601)
  rescue Slack::TokenExpiredError => e
    Setting.set("slack_token_healthy", "false")
    Setting.set("slack_token_checked_at", Time.current.iso8601)
    Rails.logger.error("TokenHealthCheck: #{e.message}")
  end
end
