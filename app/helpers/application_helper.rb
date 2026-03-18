module ApplicationHelper
  def slack_token_healthy?
    Setting.get("slack_token_healthy") != "false"
  end
end
