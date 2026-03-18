class User < ApplicationRecord
  has_secure_password validations: false

  enum :role, { admin: 0, agent: 1, viewer: 2 }

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true, if: :password_digest_changed?

  def invite!
    update!(
      invitation_token:   SecureRandom.urlsafe_base64(32),
      invitation_sent_at: Time.current,
      password_digest:    nil
    )
    InvitationMailer.invite(self).deliver_later
  end

  def invitation_pending?
    invitation_token.present? && invitation_accepted_at.nil?
  end

  def invitation_expired?
    invitation_sent_at.present? && invitation_sent_at < 7.days.ago
  end
end
