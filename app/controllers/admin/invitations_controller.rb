module Admin
  class InvitationsController < ApplicationController
    before_action :require_admin

    def index
      @users = User.order(:name)
    end

    def new
      @user = User.new
    end

    def create
      @user = User.new(name: params[:name], email: params[:email], role: params[:role])
      @user.password = SecureRandom.hex(16) # temporaire, sera remplacé à l'acceptation

      if @user.save
        @user.invite!
        redirect_to admin_root_path(tab: "users"), notice: "Invitation envoyée à #{@user.email}."
      else
        redirect_to admin_root_path(tab: "users"), alert: @user.errors.full_messages.first
      end
    end

    def resend
      @user = User.find(params[:id])
      @user.invite!
      redirect_to admin_root_path(tab: "users"), notice: "Invitation renvoyée à #{@user.email}."
    end

    def destroy
      @user = User.find(params[:id])
      @user.destroy!
      redirect_to admin_root_path(tab: "users"), notice: "Utilisateur supprimé."
    end

    private

    def require_admin
      require_role(:admin)
    end
  end
end
