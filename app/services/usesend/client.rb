module Usesend
  class ApiError < StandardError; end

  class Client
    BASE_URL = "https://app.usesend.com/api/v1"

    def initialize(api_key: nil)
      @api_key = api_key || Setting.get("usesend_api_key") || ENV.fetch("USESEND_API_KEY")
    end

    def send_email(to:, from:, subject:, html: nil, text: nil, reply_to: nil)
      body = { to: to, from: from, subject: subject }.compact
      body[:html]    = html      if html.present?
      body[:text]    = text      if text.present?
      body[:replyTo] = reply_to  if reply_to.present?

      response = connection.post("emails", body.to_json)
      data = response.body

      raise ApiError, "Usesend error: #{data["message"] || response.status}" unless response.success?

      data
    end

    private

    def connection
      @connection ||= Faraday.new(url: BASE_URL) do |f|
        f.request :json
        f.response :json
        f.headers["Authorization"] = "Bearer #{@api_key}"
        f.headers["Content-Type"]  = "application/json"
        f.options.timeout = 10
      end
    end
  end
end
