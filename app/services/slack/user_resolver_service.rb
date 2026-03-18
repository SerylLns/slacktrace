module Slack
  class UserResolverService
    def initialize(client: Slack::Client.new)
      @client = client
    end

    def resolve(slack_user_id)
      return nil if slack_user_id.blank?

      cached = SlackUser.find_by(slack_user_id: slack_user_id)
      return cached.display_name if cached&.display_name.present?

      fetch_and_cache(slack_user_id)
    rescue Slack::ApiError => e
      Rails.logger.warn("UserResolverService error for #{slack_user_id}: #{e.message}")
      slack_user_id
    end

    private

    def fetch_and_cache(slack_user_id)
      response = @client.users_info(user: slack_user_id)
      user_data = response["user"]

      display_name = user_data.dig("profile", "display_name").presence ||
                     user_data.dig("profile", "real_name").presence ||
                     user_data["name"]
      avatar_url = user_data.dig("profile", "image_48")

      slack_user = SlackUser.find_or_initialize_by(slack_user_id: slack_user_id)
      slack_user.update!(display_name: display_name, avatar_url: avatar_url)

      display_name
    end
  end
end
