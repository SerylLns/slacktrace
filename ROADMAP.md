# SlackTrace — Roadmap

## ✅ Shipped (v1)

**Core**
- Automatic ticket creation from Slack messages
- Statuses: open / in_progress / pending_info / resolved / ignored
- AI-powered priority detection + auto-tagging (Gemini Flash)
- Full ticket actions: assign, take ownership, reply, resolve, reopen, snooze
- Snooze with email reminder (1h, 4h, tomorrow 9am, next monday)
- Internal notes — team-only, not posted to Slack
- Quick reply from the ticket list (modal)
- Image attachments proxied and displayed inline

**Views**
- Dashboard: stats, charts, SLA alerts, tag trends, "my tickets" widget
- Ticket list: filters (status, priority, agent, channel, tag), fuzzy search
- Board view: tickets by agent with SLA indicators, quick assign/resolve
- Ticket detail: prev/next navigation, keyboard shortcuts, copy for Claude Code

**Search**
- Fuzzy search via pg_trgm (typo-tolerant, accent-insensitive)
- Searches text, user name, client, assigned agent, tags
- Debounced with AbortController

**SLA**
- Configurable per priority level (High / Medium / Low)
- Dashboard alert section, badges on list and detail

**Admin**
- Settings page: Slack tokens, Gemini key, Usesend key, SLA config
- User invitations (admin, agent, viewer roles)
- AI tagger configuration (domain tags, technical tags)

**Background jobs**
- SlackPollJob — incremental channel sync
- SlackEventProcessorJob — webhooks (messages, reactions, file uploads)
- SnoozeWakeupJob — wakes up snoozed tickets + sends email reminder
- SlackDigestJob / SlackWeeklyDigestJob
- TokenHealthCheckJob

**Security**
- Role-based access control (admin / agent / viewer)
- SSL enforced, CSP enabled
- Settings encrypted at rest (Active Record Encryption)
- Slack webhook signature verification

**Infra**
- Docker Compose ready for Dokploy
- GitHub Actions CI (test + RuboCop)
- IBM Plex Sans font, Darwin login animation 🐒→🧑→🤖

---

## 💡 Ideas (not prioritized)

- **Webhook outgoing** — POST to a URL on ticket resolution (Zapier, n8n)
- **CSV export** of filtered tickets
- **Reply templates** — saved common responses, one-click insert
- **Recurring ticket detection** — flag similar tickets with pg_trgm similarity
- **Personal stats** — resolved count, avg resolution time per agent
- **Recent history** — last 5 visited tickets in navbar
- **Multi-channel** — monitor multiple Slack channels with separate configs
- **CSAT** — satisfaction survey sent after resolution
- **Round-robin assignment** — auto-assign based on workload
