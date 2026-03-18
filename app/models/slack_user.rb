class SlackUser < ApplicationRecord
  validates :slack_user_id, presence: true, uniqueness: true
end
