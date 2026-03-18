class InvitationsController < ApplicationController
  skip_before_action :require_authentication

  def show
    @user = User.find_by(invitation_token: params[:token])
    return redirect_to login_path, alert: "Lien invalide ou expiré." unless @user&.invitation_pending?
    return redirect_to login_path, alert: "Ce lien a expiré. Demandez une nouvelle invitation." if @user.invitation_expired?
  end

  def update
    @user = User.find_by(invitation_token: params[:token])
    return redirect_to login_path, alert: "Lien invalide." unless @user&.invitation_pending?

    if params[:password] != params[:password_confirmation]
      flash.now[:alert] = "Les mots de passe ne correspondent pas."
      return render :show, status: :unprocessable_entity
    end

    if @user.update(password: params[:password], invitation_token: nil, invitation_accepted_at: Time.current)
      session[:user_id] = @user.id
      redirect_to root_path, notice: "Bienvenue #{@user.name} !"
    else
      flash.now[:alert] = @user.errors.full_messages.first
      render :show, status: :unprocessable_entity
    end
  end
end
