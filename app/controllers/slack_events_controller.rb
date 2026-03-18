class SlackEventsController < ApplicationController
  skip_before_action :require_authentication
  skip_before_action :verify_authenticity_token

  def create
    body = request.raw_post
    verify_signature!(body)

    payload = JSON.parse(body)

    # Handshake initial lors de la config de l'app Slack
    if payload["type"] == "url_verification"
      render json: { challenge: payload["challenge"] }
      return
    end

    SlackEventProcessorJob.perform_later(payload)
    head :ok
  rescue => e
    Rails.logger.error("SlackEventsController: #{e.message}")
    head :unauthorized
  end

  private

  def verify_signature!(body)
    timestamp  = request.headers["X-Slack-Request-Timestamp"]
    signature  = request.headers["X-Slack-Signature"]
    secret     = Setting.get("slack_signing_secret") || ENV.fetch("SLACK_SIGNING_SECRET")

    raise "Missing Slack headers" unless timestamp && signature

    # Bloque les replay attacks (requêtes vieilles de +5 min)
    raise "Timestamp too old" if (Time.now.to_i - timestamp.to_i).abs > 300

    expected = "v0=" + OpenSSL::HMAC.hexdigest("SHA256", secret, "v0:#{timestamp}:#{body}")
    raise "Invalid signature" unless ActiveSupport::SecurityUtils.secure_compare(expected, signature)
  end
end
