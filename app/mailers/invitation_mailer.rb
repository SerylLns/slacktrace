class InvitationMailer < ApplicationMailer
  default from: "SlackTrace <noreply@#{ENV.fetch('APP_HOST', 'slacktrace.app')}>"

  def invite(user)
    @user            = user
    @invitation_url  = accept_invitation_url(token: user.invitation_token)
    mail(to: user.email, subject: "Vous êtes invité sur SlackTrace")
  end
end
