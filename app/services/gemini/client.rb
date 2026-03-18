module Gemini
  class ApiError < StandardError; end

  class Client
    BASE_URL = "https://generativelanguage.googleapis.com/v1beta"
    MODEL    = "gemini-2.5-flash"

    def initialize(api_key: nil)
      @api_key = api_key || Setting.get("gemini_api_key") || ENV.fetch("GEMINI_API_KEY")
    end

    def generate(prompt, temperature: 0.3)
      response = connection.post("models/#{MODEL}:generateContent") do |req|
        req.headers["x-goog-api-key"] = @api_key
        req.body = {
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { temperature: temperature, maxOutputTokens: 200 }
        }.to_json
      end

      body = response.body
      raise ApiError, "Gemini error: #{body["error"]&.dig("message")}" if body["error"]

      body.dig("candidates", 0, "content", "parts", 0, "text")&.strip
    end

    private

    def connection
      @connection ||= Faraday.new(url: BASE_URL) do |f|
        f.request :json
        f.response :json
        f.options.timeout = 15
        f.options.open_timeout = 5
      end
    end
  end
end
