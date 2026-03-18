module Admin
  class SettingsController < ApplicationController
    before_action :require_admin

    def edit
      @settings = {
        slack_bot_token:      Setting.get("slack_bot_token"),
        slack_signing_secret: Setting.get("slack_signing_secret"),
        slack_channel_id:     Setting.get("slack_channel_id"),
        slack_workspace:      Setting.get("slack_workspace"),
        gemini_api_key:       Setting.get("gemini_api_key")
      }
    end

    def update
      params.require(:settings).each do |key, value|
        Setting.set(key, value) if value.present?
      end

      redirect_to edit_admin_settings_path, notice: "Paramètres mis à jour."
    end

    private

    def require_admin
      require_role(:admin)
    end
  end
end
