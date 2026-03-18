require "test_helper"

# Fakes injectés via define_singleton_method — pas besoin de lib de mock
class FakeSlackClient
  def conversations_info(channel:) = { "channel" => { "name" => "support" } }
  def reactions_get(**) = { "message" => { "reactions" => [] } }
end

class FakeUserResolver
  def resolve(_id) = "Test User"
end

class SlackEventProcessorJobTest < ActiveSupport::TestCase
  setup do
    # Override Slack::Client.new et Slack::UserResolverService.new pour tous les tests
    @orig_client_new   = Slack::Client.method(:new)
    @orig_resolver_new = Slack::UserResolverService.method(:new)

    Slack::Client.define_singleton_method(:new) { |**_| FakeSlackClient.new }
    Slack::UserResolverService.define_singleton_method(:new) { |**_| FakeUserResolver.new }

    # TagTicketJob ne doit pas réellement tourner
    @orig_tag_job = TagTicketJob.method(:perform_later)
    TagTicketJob.define_singleton_method(:perform_later) { |*| nil }
  end

  teardown do
    Slack::Client.define_singleton_method(:new, @orig_client_new)
    Slack::UserResolverService.define_singleton_method(:new, @orig_resolver_new)
    TagTicketJob.define_singleton_method(:perform_later, @orig_tag_job)
  end

  # ─── Helpers ───────────────────────────────────────────────────────────────

  def msg(ts:, text: "LOW - problème affichage", subtype: nil, files: nil, bot_id: nil, channel: "C0TEST")
    event = { "type" => "message", "text" => text, "ts" => ts,
              "user" => "U0USER1", "channel" => channel, "channel_type" => "channel" }
    event["subtype"] = subtype if subtype
    event["files"]   = files   if files
    event["bot_id"]  = bot_id  if bot_id
    { "event" => event }
  end

  def reaction_payload(type:, ts:, channel: "C0TEST")
    { "event" => { "type" => type, "user" => "U0AGENT1", "reaction" => "white_check_mark",
                   "item" => { "type" => "message", "ts" => ts, "channel" => channel } } }
  end

  # ─── Création de ticket ────────────────────────────────────────────────────

  test "crée un ticket à partir d'un message normal" do
    assert_difference "Ticket.count", 1 do
      SlackEventProcessorJob.perform_now(msg(ts: "1000000001.001"))
    end

    t = Ticket.find_by!(slack_ts: "1000000001.001")
    assert_equal "C0TEST", t.channel
    assert_equal "support", t.channel_name
    assert_equal "Test User", t.user_name
    assert t.low?
    assert t.open?
  end

  test "ne crée pas de doublon si le ticket existe déjà" do
    Ticket.create!(slack_ts: "1000000002.001", channel: "C0TEST", user_name: "x", text: "x", status: :open, priority: :low)

    assert_no_difference "Ticket.count" do
      SlackEventProcessorJob.perform_now(msg(ts: "1000000002.001"))
    end
  end

  test "crée un événement 'created' avec le ticket" do
    SlackEventProcessorJob.perform_now(msg(ts: "1000000003.001"))
    t = Ticket.find_by!(slack_ts: "1000000003.001")
    assert t.events.exists?(event_type: "created")
  end

  test "détecte la priorité HIGH dans le texte" do
    SlackEventProcessorJob.perform_now(msg(ts: "1000000004.001", text: "HIGH - bug critique"))
    assert Ticket.find_by!(slack_ts: "1000000004.001").high?
  end

  # ─── Subtypes ──────────────────────────────────────────────────────────────

  test "crée un ticket pour file_share" do
    files = [{ "url_private" => "https://files.slack.com/img.png", "mimetype" => "image/png",
               "name" => "img.png", "thumb_360" => nil, "thumb_80" => nil }]

    assert_difference "Ticket.count", 1 do
      SlackEventProcessorJob.perform_now(msg(ts: "2000000001.001", subtype: "file_share", files: files))
    end

    t = Ticket.find_by!(slack_ts: "2000000001.001")
    assert_equal 1, t.attachments.count
    assert_equal "image/png", t.attachments.first.file_type
  end

  test "ignore channel_join et autres subtypes" do
    assert_no_difference "Ticket.count" do
      SlackEventProcessorJob.perform_now(msg(ts: "2000000002.001", subtype: "channel_join"))
    end
  end

  test "ignore les messages de bot" do
    assert_no_difference "Ticket.count" do
      SlackEventProcessorJob.perform_now(msg(ts: "2000000003.001", bot_id: "B0BOT"))
    end
  end

  test "ignore un payload sans event" do
    assert_nothing_raised { SlackEventProcessorJob.perform_now({}) }
    assert_nothing_raised { SlackEventProcessorJob.perform_now({ "event" => nil }) }
  end

  # ─── Thread reply ──────────────────────────────────────────────────────────

  test "crée un commentaire pour une réponse dans un thread" do
    ticket = Ticket.create!(slack_ts: "3000000001.000", channel: "C0TEST",
                            user_id: "U0USER1", user_name: "Test User",
                            text: "initial", status: :open, priority: :low)

    reply = { "event" => { "type" => "message", "text" => "plus d'infos",
                           "ts" => "3000000001.111", "thread_ts" => "3000000001.000",
                           "user" => "U0USER1", "channel" => "C0TEST", "channel_type" => "channel" } }

    assert_difference "TicketComment.count", 1 do
      SlackEventProcessorJob.perform_now(reply)
    end

    assert_equal "plus d'infos", ticket.comments.last.text
  end

  test "repasse pending_info en in_progress quand le demandeur répond" do
    ticket = Ticket.create!(slack_ts: "3000000002.000", channel: "C0TEST",
                            user_id: "U0USER1", user_name: "Test User",
                            text: "problème", status: :pending_info, priority: :low)

    reply = { "event" => { "type" => "message", "text" => "réponse",
                           "ts" => "3000000002.111", "thread_ts" => "3000000002.000",
                           "user" => "U0USER1", "channel" => "C0TEST", "channel_type" => "channel" } }

    SlackEventProcessorJob.perform_now(reply)
    assert_equal "in_progress", ticket.reload.status
  end

  test "ne repasse pas en in_progress si la réponse vient d'un autre user" do
    ticket = Ticket.create!(slack_ts: "3000000003.000", channel: "C0TEST",
                            user_id: "U0USER1", user_name: "Test User",
                            text: "problème", status: :pending_info, priority: :low)

    reply = { "event" => { "type" => "message", "text" => "réponse agent",
                           "ts" => "3000000003.111", "thread_ts" => "3000000003.000",
                           "user" => "U0AGENT1", "channel" => "C0TEST", "channel_type" => "channel" } }

    SlackEventProcessorJob.perform_now(reply)
    assert_equal "pending_info", ticket.reload.status
  end
end
