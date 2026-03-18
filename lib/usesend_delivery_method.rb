class UsesendDeliveryMethod
  def initialize(settings)
    @settings = settings
  end

  def deliver!(mail)
    from    = mail[:from]&.addresses&.first || "noreply@slacktrace.app"
    to      = mail[:to]&.addresses
    subject = mail.subject
    html    = mail.html_part&.decoded
    text    = mail.text_part&.decoded

    Usesend::Client.new.send_email(
      from:    from,
      to:      to,
      subject: subject,
      html:    html,
      text:    text
    )
  rescue Usesend::ApiError => e
    Rails.logger.error("UsesendDeliveryMethod: #{e.message}")
    raise
  end
end
