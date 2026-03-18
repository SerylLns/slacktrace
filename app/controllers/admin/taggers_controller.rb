module Admin
  class TaggersController < ApplicationController
    before_action :require_admin

    def edit
      @service       = Gemini::TaggerService.new
      @prompt        = @service.current_prompt_template
      @domain_tags   = @service.current_domain_tags.join(", ")
      @technical_tags = @service.current_technical_tags.join(", ")
    end

    def update
      Setting.set("gemini_tagger_prompt", params[:prompt])           if params[:prompt].present?
      Setting.set("gemini_domain_tags", params[:domain_tags])         if params.key?(:domain_tags)
      Setting.set("gemini_technical_tags", params[:technical_tags])   if params.key?(:technical_tags)
      redirect_to edit_admin_tagger_path, notice: "Paramètres mis à jour."
    end

    def test
      text = params[:text].to_s.strip
      if text.blank?
        render json: { error: "Texte vide" }, status: :unprocessable_entity and return
      end

      tags = Gemini::TaggerService.new.test(text)
      render json: { tags: tags }
    rescue Gemini::ApiError => e
      render json: { error: e.message }, status: :unprocessable_entity
    end

    private

    def require_admin
      require_role(:admin)
    end
  end
end
