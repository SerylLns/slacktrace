require "usesend_delivery_method"

Rails.application.config.after_initialize do
  ActionMailer::Base.add_delivery_method :usesend, UsesendDeliveryMethod
  ActionMailer::Base.delivery_method = :usesend
end

ActionMailer::Base.default_url_options = { host: ENV.fetch("APP_HOST", "localhost:3000") }
