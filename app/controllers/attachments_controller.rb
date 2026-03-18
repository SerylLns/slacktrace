class AttachmentsController < ApplicationController
  def show
    attachment = TicketAttachment.find(params[:id])
    token = Setting.get("slack_bot_token") || ENV.fetch("SLACK_BOT_TOKEN")

    response = Faraday.get(attachment.file_url) do |req|
      req.headers["Authorization"] = "Bearer #{token}"
    end

    if response.success?
      content_type = attachment.file_type.presence || response.headers["content-type"] || "application/octet-stream"
      send_data response.body,
                type:        content_type,
                filename:    attachment.file_name || "attachment",
                disposition: "inline"
    else
      head :not_found
    end
  end
end
