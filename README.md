# SlackTrace

Turn your Slack support channels into a fully-featured ticket management system. Assign, prioritize, reply, and resolve tickets directly from the web interface — everything syncs back to Slack in real time.

**Stack:** Rails 8.1 · PostgreSQL · Solid Queue · Solid Cache · Solid Cable · Gemini AI

---

## Features

- **Automatic ticket creation** from Slack messages — with AI-powered priority detection and auto-tagging (Gemini)
- **Full ticket lifecycle** — assign, take ownership, request info, resolve, reopen, snooze
- **Internal notes** — team-only comments, not posted to Slack
- **Quick reply** from the ticket list without leaving the page
- **Board view** — tickets grouped by agent with SLA indicators
- **Configurable SLA** per priority level with dashboard alerts
- **Fuzzy search** — accent-insensitive, typo-tolerant (pg_trgm)
- **Slack image attachments** proxied and displayed inline
- **Browser notifications** for new incoming tickets
- **Email reminders** when snoozed tickets wake up
- **Keyboard shortcuts** — `j`/`k` next/prev, `r` reply, `b` back, `⌘K` search

---

## Requirements

- Ruby 3.4.8
- PostgreSQL 16+
- A Slack workspace with admin rights

---

## 1. Create the Slack App

### 1.1 Create the app

1. Go to [api.slack.com/apps](https://api.slack.com/apps)
2. Click **Create New App** → **From scratch**
3. Name it (e.g. `SlackTrace`) and select your workspace
4. Click **Create App**

### 1.2 Configure OAuth Scopes

In **OAuth & Permissions** → **Bot Token Scopes**, add:

| Scope | Purpose |
|-------|---------|
| `channels:history` | Read messages from public channels |
| `channels:read` | List channels |
| `chat:write` | Post messages in threads |
| `reactions:read` | Read emoji reactions |
| `reactions:write` | Add/remove reactions |
| `users:read` | Resolve user display names |
| `groups:history` | Read private channel messages (optional) |

### 1.3 Enable Event Subscriptions

In **Event Subscriptions**:

1. Toggle **Enable Events** on
2. Set **Request URL** to `https://your-domain.com/slack/events`
   - Slack will send a verification request — your app must be deployed to validate
3. Under **Subscribe to bot events**, add:
   - `message.channels`
   - `reaction_added`
   - `reaction_removed`

### 1.4 Install the app

1. Go to **Install App**
2. Click **Install to Workspace** → Allow
3. Copy the **Bot User OAuth Token** (`xoxb-...`) → this is your `SLACK_BOT_TOKEN`

### 1.5 Get the Signing Secret

In **Basic Information** → **App Credentials** → copy the **Signing Secret** → this is your `SLACK_SIGNING_SECRET`

### 1.6 Invite the bot to your channels

In each Slack channel you want to monitor:

```
/invite @SlackTrace
```

Then get the channel ID (right-click the channel → **Copy link** → the ID is the `C...` code at the end) → this is your `SLACK_CHANNEL_ID`.

---

## 2. Local Setup

```bash
git clone https://github.com/SerylLns/slacktrace
cd slacktrace
cp .env.example .env
```

Fill in `.env`:

```bash
SLACK_BOT_TOKEN=xoxb-...
SLACK_SIGNING_SECRET=...
SLACK_CHANNEL_ID=C...
SLACK_WORKSPACE=yourworkspace   # your slack.com subdomain (for message links)
GEMINI_API_KEY=...              # aistudio.google.com
USESEND_API_KEY=...             # usesend.com
APP_HOST=localhost:3000
```

```bash
bundle install
bin/rails db:create db:migrate
bin/dev
```

App is available at [http://localhost:3000](http://localhost:3000).

Create your first admin:

```bash
bin/rails console
User.create!(name: "Your Name", email: "you@example.com", password: "yourpassword", role: :admin)
```

---

## 3. Deploy with Dokploy

### 3.1 Environment variables

```bash
RAILS_MASTER_KEY=           # contents of config/master.key
POSTGRES_PASSWORD=          # strong password for the DB
RAILS_ENV=production
APP_HOST=your-domain.com
SLACK_BOT_TOKEN=xoxb-...
SLACK_SIGNING_SECRET=...
SLACK_CHANNEL_ID=C...
SLACK_WORKSPACE=...
GEMINI_API_KEY=...
USESEND_API_KEY=...
SOLID_QUEUE_IN_PUMA=true
```

### 3.2 Deploy

1. In Dokploy → **New Service** → **Application** → connect your Git repo
2. Deployment type: **Docker Compose**
3. Paste the environment variables above
4. Click **Deploy**

On first boot, PostgreSQL automatically creates the 4 required databases (`slacktrace_production`, `_cache`, `_queue`, `_cable`) via `docker/init-db.sql`.

### 3.3 After first deployment

Set the Slack Events URL to your domain (see step 1.3) and validate the Slack verification request.

---

## 4. Encryption setup

Generate encryption keys for the `settings` table (API tokens stored in DB):

```bash
bin/rails db:encryption:init
# → paste the output into:
VISUAL="nano" bin/rails credentials:edit
```

Then run migrations:

```bash
bin/rails db:migrate
```

---

## Architecture

```
Slack ──webhook──▶ /slack/events ──▶ SlackEventProcessorJob
                                          ├─ new message  → Ticket + TagTicketJob (Gemini)
                                          ├─ thread reply → TicketComment
                                          └─ emoji reaction → status change

Background (Solid Queue)
  ├─ SlackPollJob      — incremental channel sync (every minute)
  ├─ SnoozeWakeupJob   — wake up snoozed tickets (every 5 min)
  ├─ SlackDigestJob    — daily digest at 9am
  └─ TokenHealthCheckJob — hourly Slack token check

Web interface
  ├─ Dashboard   : stats, charts, SLA alerts, trends
  ├─ /tickets    : filtered list + quick reply + fuzzy search
  ├─ /tickets/:id : detail, reply, internal notes, snooze, history
  └─ /tickets/board : kanban by agent
```

---

## Environment variables

| Variable | Required | Description |
|----------|----------|-------------|
| `SLACK_BOT_TOKEN` | ✅ | Bot token `xoxb-...` |
| `SLACK_SIGNING_SECRET` | ✅ | Webhook signature verification |
| `RAILS_MASTER_KEY` | ✅ | Credentials decryption key |
| `POSTGRES_PASSWORD` | ✅ (Docker) | PostgreSQL password |
| `APP_HOST` | ✅ | App domain (without `https://`) |
| `SLACK_CHANNEL_ID` | ✅ | Channel(s) to monitor (`C...`) |
| `SLACK_WORKSPACE` | ✅ | Slack subdomain for message links |
| `GEMINI_API_KEY` | ✅ | Auto-tagging via Gemini Flash |
| `USESEND_API_KEY` | ✅ | Invitation emails |
| `SOLID_QUEUE_IN_PUMA` | prod | Set to `"true"` to run Solid Queue inside Puma |

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).
