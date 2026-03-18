require "test_helper"

class TicketMailerTest < ActionMailer::TestCase
  setup do
    @user = User.create!(
      name: "Thomas Agent",
      email: "thomas@example.com",
      password: "password123",
      role: :agent
    )

    @ticket = Ticket.create!(
      slack_ts: "9999999999.001",
      channel: "C0TEST123",
      channel_name: "support",
      user_name: "SerylLns",
      client: "Acme Corp",
      text: "HIGH - Acme Corp - Impossible de se connecter depuis ce matin",
      status: :open,
      priority: :high
    )
  end

  teardown do
    @user.destroy
    @ticket.destroy
  end

  # ─── snooze_reminder ───────────────────────────────────────────────────────

  test "snooze_reminder : destinataire correct" do
    mail = TicketMailer.snooze_reminder(@ticket, @user)
    assert_equal ["thomas@example.com"], mail.to
  end

  test "snooze_reminder : sujet contient le nom du ticket et son ID" do
    mail = TicketMailer.snooze_reminder(@ticket, @user)
    assert_includes mail.subject, @ticket.id.to_s
    assert_includes mail.subject, "SerylLns"
  end

  test "snooze_reminder : corps HTML contient les infos du ticket" do
    mail = TicketMailer.snooze_reminder(@ticket, @user)
    html = mail.html_part.body.to_s

    assert_includes html, "Thomas Agent"
    assert_includes html, "SerylLns"
    assert_includes html, "Acme Corp"
  end

  test "snooze_reminder : corps texte contient le lien vers le ticket" do
    mail = TicketMailer.snooze_reminder(@ticket, @user)
    text = mail.text_part.body.to_s

    assert_includes text, "tickets/#{@ticket.id}"
  end

  test "snooze_reminder : expéditeur contient noreply" do
    mail = TicketMailer.snooze_reminder(@ticket, @user)
    assert_match /noreply@/, mail[:from].to_s
  end

  test "snooze_reminder : est bien mis en file d'attente via deliver_later" do
    assert_enqueued_emails 1 do
      TicketMailer.snooze_reminder(@ticket, @user).deliver_later
    end
  end
end
