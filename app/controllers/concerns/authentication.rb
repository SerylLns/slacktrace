module Authentication
  extend ActiveSupport::Concern

  included do
    helper_method :current_user, :logged_in?
    before_action :require_authentication
  end

  private

  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end

  def logged_in?
    current_user.present?
  end

  def require_authentication
    unless logged_in?
      redirect_to login_path, alert: "Veuillez vous connecter."
    end
  end

  def require_role(*roles)
    unless roles.any? { |r| current_user&.send("#{r}?") }
      redirect_to root_path, alert: "Accès non autorisé."
    end
  end
end
