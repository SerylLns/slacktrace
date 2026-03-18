module Slack
  class TokenExpiredError < StandardError; end
  class ApiError < StandardError; end

  class Client
    BASE_URL = "https://slack.com/api"

    def initialize(bot_token: nil)
      @bot_token = bot_token || Setting.get("slack_bot_token") || ENV.fetch("SLACK_BOT_TOKEN")
    end

    def auth_test
      post("auth.test")
    end

    def conversations_history(channel:, oldest: nil, limit: 200)
      params = { channel: channel, limit: limit }
      params[:oldest] = oldest.to_f.to_s if oldest
      post("conversations.history", params)
    end

    def reactions_get(channel:, timestamp:)
      post("reactions.get", { channel: channel, timestamp: timestamp, full: true })
    end

    def conversations_replies(channel:, ts:)
      post("conversations.replies", { channel: channel, ts: ts })
    end

    def conversations_info(channel:)
      post("conversations.info", { channel: channel })
    end

    def users_info(user:)
      post("users.info", { user: user })
    end

    def reactions_add(channel:, timestamp:, name:)
      post("reactions.add", { channel: channel, timestamp: timestamp, name: name })
    rescue ApiError => e
      raise unless e.message.include?("already_reacted")
    end

    def reactions_remove(channel:, timestamp:, name:)
      post("reactions.remove", { channel: channel, timestamp: timestamp, name: name })
    rescue ApiError => e
      raise unless e.message.include?("no_reaction")
    end

    def chat_post_message(channel:, text:, thread_ts: nil)
      params = { channel: channel, text: text }
      params[:thread_ts] = thread_ts if thread_ts
      post("chat.postMessage", params)
    end

    private

    def connection
      @connection ||= Faraday.new(url: BASE_URL) do |f|
        f.request :url_encoded
        f.request :retry, max: 3, interval: 1, backoff_factor: 2,
          exceptions: [Faraday::TimeoutError, Faraday::ConnectionFailed]
        f.response :json
        f.headers["Authorization"] = "Bearer #{@bot_token}"
        f.options.timeout = 15
        f.options.open_timeout = 5
      end
    end

    def post(method, params = {})
      response = connection.post(method, params)
      body = response.body

      if body["error"] == "token_expired" || body["error"] == "invalid_auth"
        raise TokenExpiredError, "Slack token expired or invalid: #{body['error']}"
      end

      unless body["ok"]
        raise ApiError, "Slack API error on #{method}: #{body['error']}"
      end

      body
    end
  end
end
