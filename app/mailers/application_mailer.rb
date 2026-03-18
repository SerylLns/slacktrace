class ApplicationMailer < ActionMailer::Base
  default from: "SlackTrace <noreply@#{ENV.fetch('APP_HOST', 'slacktrace.app')}>"
  layout "mailer"
end
