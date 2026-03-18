module Admin
  class DashboardController < ApplicationController
    before_action :require_admin

    def show
      # Settings
      @settings = {
        slack_bot_token:      Setting.get("slack_bot_token"),
        slack_signing_secret: Setting.get("slack_signing_secret"),
        slack_channel_id:     Setting.get("slack_channel_id"),
        slack_workspace:      Setting.get("slack_workspace"),
        gemini_api_key:       Setting.get("gemini_api_key"),
        usesend_api_key:      Setting.get("usesend_api_key")
      }

      # Tagger
      @service        = Gemini::TaggerService.new
      @prompt         = @service.current_prompt_template
      @domain_tags    = @service.current_domain_tags.join(", ")
      @technical_tags = @service.current_technical_tags.join(", ")

      # Users
      @users = User.order(:name)
      @new_user = User.new
    end

    private

    def require_admin
      require_role(:admin)
    end
  end
end
