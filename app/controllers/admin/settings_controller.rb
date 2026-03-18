module Admin
  class SettingsController < ApplicationController
    before_action :require_admin

    def update
      params.require(:settings).each do |key, value|
        Setting.set(key, value) if value.present?
      end

      redirect_to admin_root_path(tab: "settings"), notice: "Paramètres mis à jour."
    end

    private

    def require_admin
      require_role(:admin)
    end
  end
end
