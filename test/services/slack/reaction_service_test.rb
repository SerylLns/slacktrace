require "test_helper"

class Slack::ReactionServiceTest < ActiveSupport::TestCase
  test "EMOJI_STATUS_MAP contient tous les statuts" do
    assert_includes Slack::ReactionService::EMOJI_STATUS_MAP.values, :in_progress
    assert_includes Slack::ReactionService::EMOJI_STATUS_MAP.values, :resolved
    assert_includes Slack::ReactionService::EMOJI_STATUS_MAP.values, :open
    assert_includes Slack::ReactionService::EMOJI_STATUS_MAP.values, :ignored
    assert_includes Slack::ReactionService::EMOJI_STATUS_MAP.values, :pending_info
  end

  test "PRIORITY_ORDER respecte l'ordre attendu" do
    order = Slack::ReactionService::PRIORITY_ORDER
    assert order[:resolved] > order[:in_progress]
    assert order[:in_progress] > order[:open]
    assert order[:pending_info] > order[:open]
  end

  test "determine_status retourne nil si aucune réaction connue" do
    service = Slack::ReactionService.new(client: nil)
    result = service.send(:determine_status, [{ "name" => "thumbsup" }])
    assert_nil result
  end

  test "determine_status retourne le statut de plus haute priorité" do
    service = Slack::ReactionService.new(client: nil)
    reactions = [
      { "name" => "eyes" },           # in_progress
      { "name" => "white_check_mark" } # resolved (priorité plus haute)
    ]
    assert_equal :resolved, service.send(:determine_status, reactions)
  end

  test "find_actor retourne le dernier user de la réaction" do
    service = Slack::ReactionService.new(client: nil)
    reactions = [{ "name" => "eyes", "users" => ["U001", "U002"] }]
    assert_equal "U002", service.send(:find_actor, reactions, :in_progress)
  end
end
