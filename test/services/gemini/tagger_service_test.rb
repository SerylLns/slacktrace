require "test_helper"

class Gemini::TaggerServiceTest < ActiveSupport::TestCase
  setup do
    @service = Gemini::TaggerService.new(client: nil)
  end

  test "parse_tags retourne un tableau de tags propres" do
    result = @service.send(:parse_tags, "task_calendar, performance, front")
    assert_equal ["task_calendar", "performance", "front"], result
  end

  test "parse_tags passe en minuscules" do
    result = @service.send(:parse_tags, "Task_Calendar, PERFORMANCE")
    assert_equal ["task_calendar", "performance"], result
  end

  test "parse_tags supprime les caractères invalides" do
    result = @service.send(:parse_tags, "task-calendar, bug!, performance!")
    assert_equal ["task-calendar", "bug", "performance"], result
  end

  test "parse_tags déduplique" do
    result = @service.send(:parse_tags, "bug, bug, performance")
    assert_equal ["bug", "performance"], result
  end

  test "parse_tags limite à MAX_TAGS" do
    tags = (1..10).map { |i| "tag#{i}" }.join(", ")
    result = @service.send(:parse_tags, tags)
    assert_equal Gemini::TaggerService::MAX_TAGS, result.length
  end

  test "parse_tags retourne [] si réponse vide" do
    assert_equal [], @service.send(:parse_tags, "")
    assert_equal [], @service.send(:parse_tags, nil)
  end

  test "DEFAULT_PROMPT contient les variables nécessaires" do
    prompt = Gemini::TaggerService::DEFAULT_PROMPT
    assert_includes prompt, "%{text}"
    assert_includes prompt, "%{max_tags}"
    assert_includes prompt, "%{domain_tags}"
    assert_includes prompt, "%{technical_tags}"
  end

  test "extract_client détecte le client dans le format standard" do
    assert_equal "Decrevel", Ticket.extract_client("HIGH - Decrevel - Calendrier tâches")
    assert_equal "Coprovisor", Ticket.extract_client("MED - Coprovisor - Informations propriétaire")
    assert_nil Ticket.extract_client("Bug quelconque sans format")
  end
end
