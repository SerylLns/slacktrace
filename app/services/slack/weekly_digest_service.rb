module Slack
  class WeeklyDigestService
    def initialize(channel_id: nil, client: Slack::Client.new)
      @channel_id = channel_id || Setting.get("slack_channel_id") || ENV["SLACK_CHANNEL_ID"]
      @client = client
      @week_start = 7.days.ago.beginning_of_day
      @week_end   = Time.current
    end

    def call
      @client.chat_post_message(channel: @channel_id, text: build_digest)
    end

    private

    def build_digest
      created  = Ticket.where(created_at: @week_start..@week_end)
      resolved = Ticket.resolved.where(resolved_at: @week_start..@week_end)

      lines = []
      lines << "📅 *Résumé hebdomadaire SlackTrace* — semaine du #{@week_start.strftime("%d/%m")} au #{@week_end.strftime("%d/%m/%Y")}"
      lines << "#{"-" * 40}"
      lines << ""

      # Volume
      lines << "*Volume de la semaine*"
      lines << "🆕 Nouveaux tickets : *#{created.count}*"
      lines << "✅ Résolus : *#{resolved.count}*"
      lines << "📈 Taux de résolution : *#{resolution_rate(created.count, resolved.count)}*"
      lines << ""

      # État actuel
      lines << "*État actuel*"
      lines << "📬 Ouverts : *#{Ticket.open.count}*"
      lines << "👀 En cours : *#{Ticket.in_progress.count}*"
      lines << "🔍 En attente d'info : *#{Ticket.pending_info.count}*"
      lines << ""

      # Temps moyen
      avg = avg_resolution_time(resolved)
      lines << "⏱️ Temps moyen de résolution : *#{avg || "—"}*"
      lines << ""

      # Top agents
      top = top_agents(resolved)
      if top.any?
        lines << "*Top agents de la semaine*"
        top.each_with_index do |(agent, count), i|
          medal = ["🥇", "🥈", "🥉"][i] || "•"
          lines << "#{medal} #{agent} — *#{count}* résolu(s)"
        end
        lines << ""
      end

      # Priorités créées
      by_priority = created.group(:priority).count
      if by_priority.any?
        lines << "*Tickets créés par priorité*"
        lines << "🔴 High : *#{by_priority[2] || 0}*  🟡 Medium : *#{by_priority[1] || 0}*  🟢 Low : *#{by_priority[0] || 0}*  ❓ Non classé : *#{by_priority[3] || 0}*"
        lines << ""
      end

      # Tickets high toujours ouverts
      high_open = Ticket.high.where.not(status: [:resolved, :ignored])
      if high_open.any?
        lines << "⚠️ *#{high_open.count} ticket(s) High encore ouverts*"
      end

      lines.join("\n")
    end

    def resolution_rate(created, resolved)
      return "—" if created.zero?
      "#{(resolved.to_f / created * 100).round}%"
    end

    def avg_resolution_time(resolved)
      tickets = resolved.where.not(resolved_at: nil)
      return nil if tickets.empty?

      total_hours = tickets.sum { |t| (t.resolved_at - t.created_at) / 1.hour }
      hours = (total_hours / tickets.count).round(1)
      hours >= 24 ? "#{(hours / 24).round(1)}j" : "#{hours}h"
    end

    def top_agents(resolved)
      resolved.where.not(assigned_to: nil)
              .group(:assigned_to)
              .count
              .sort_by { |_, v| -v }
              .first(3)
    end
  end
end
