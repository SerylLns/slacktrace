module Gemini
  class TaggerService
    MAX_TAGS = 5

    DOMAIN_TAGS = %w[
      task_calendar task_checklist task_photo task_sync
      stay_import stay_status stay_expenses
      integration_beds integration_airbnb integration_booking
      scenario housing owner user_account token_webhook
      performance notification
    ].freeze

    TECHNICAL_TAGS = %w[
      front back api mobile ui ux
      mail sms whatsapp
      bug regression crash timeout
      scraping import export csv
      auth permissions admin
    ].freeze

    DEFAULT_PROMPT = <<~PROMPT
      Tu es un assistant de support pour Jana, un logiciel de gestion de conciergerie et locations courte durée.
      Analyse ce ticket et choisis entre 1 et %{max_tags} tags pertinents.

      Ticket :
      """
      %{text}
      """

      Tags domaine métier disponibles :
      %{domain_tags}

      Tags techniques disponibles :
      %{technical_tags}

      Règles :
      - Choisis EN PRIORITÉ dans les listes ci-dessus
      - Tu peux créer un tag libre (snake_case, court) si aucun ne correspond
      - Mélange domaine + technique si pertinent (ex: task_calendar, performance, front)
      - Maximum %{max_tags} tags, minimum 1

      Réponds UNIQUEMENT avec les tags séparés par des virgules, rien d'autre.
      Exemple : task_calendar, performance, front
    PROMPT

    def initialize(client: Gemini::Client.new)
      @client = client
    end

    def tag(ticket)
      response = @client.generate(build_prompt(ticket.text))
      parse_tags(response)
    rescue Gemini::ApiError => e
      Rails.logger.warn("GeminiTagger error for ticket #{ticket.id}: #{e.message}")
      []
    end

    def test(text)
      response = @client.generate(build_prompt(text))
      parse_tags(response)
    rescue Gemini::ApiError => e
      raise e
    end

    def self.default_prompt
      DEFAULT_PROMPT
    end

    def current_prompt_template
      Setting.get("gemini_tagger_prompt").presence || DEFAULT_PROMPT
    end

    def current_domain_tags
      stored = Setting.get("gemini_domain_tags")
      stored.present? ? stored.split(",").map(&:strip) : DOMAIN_TAGS
    end

    def current_technical_tags
      stored = Setting.get("gemini_technical_tags")
      stored.present? ? stored.split(",").map(&:strip) : TECHNICAL_TAGS
    end

    private

    def build_prompt(text)
      current_prompt_template % {
        text:           text,
        max_tags:       MAX_TAGS,
        domain_tags:    current_domain_tags.join(", "),
        technical_tags: current_technical_tags.join(", ")
      }
    end

    def parse_tags(response)
      return [] if response.blank?

      response.downcase
              .split(",")
              .map(&:strip)
              .map { |t| t.gsub(/[^a-z0-9\-_]/, "") }
              .reject(&:blank?)
              .uniq
              .first(MAX_TAGS)
    end
  end
end
