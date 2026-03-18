# Contributing to SlackTrace

Thanks for your interest in SlackTrace! Here's how to contribute effectively.

## Local setup

```bash
git clone https://github.com/SerylLns/slacktrace
cd slacktrace
bundle install
cp .env.example .env   # fill in your variables
bin/rails db:create db:migrate
bin/dev
```

## Architecture

```
app/
├── controllers/        # HTTP layer (thin — delegate to services)
├── models/             # ActiveRecord + scopes
├── services/
│   ├── slack/          # Slack client, poller, reactions, user resolver
│   └── gemini/         # AI auto-tagging
├── jobs/               # Background jobs (Solid Queue)
├── mailers/            # Email notifications
└── javascript/
    └── controllers/    # Stimulus controllers
```

**Architecture rules:**
- Business logic lives in `app/services/`, not in controllers or models
- One service = one responsibility (SRP)
- Controllers are thin — they delegate to services
- Never modify existing migrations — create a new one instead

## Running tests

```bash
bin/rails test                        # all tests
bin/rails test test/jobs/             # a directory
bin/rails test test/jobs/slack_event_processor_job_test.rb  # a single file
```

Tests use Minitest (Rails native). No fixtures — objects are created in the DB within each test and cleaned up via `teardown`.

Slack and Gemini API calls are stubbed using plain Ruby fakes (no mocking library needed).

## Submitting a PR

1. Fork + branch from `main`
2. One logical commit per feature
3. `bin/rails test` must pass
4. `bundle exec rubocop` without blocking errors
5. PR with a clear description of what it does and why

## Add RAILS_MASTER_KEY to GitHub Secrets

Required for CI to run:
```
GitHub → Settings → Secrets → Actions → New secret
Name:  RAILS_MASTER_KEY
Value: contents of config/master.key
```

## What we're looking for

- Bug fixes
- Missing tests
- New Slack integrations (multi-channel, etc.)
- UI improvements
- Performance improvements

## What we don't want

- Heavy dependencies without prior discussion
- Cosmetic refactors without functional value
- Breaking changes to existing migrations
