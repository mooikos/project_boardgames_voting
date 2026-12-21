# Setup & Deployment History

Exact commands used to run **Boardgames Voting** locally and deploy it to **Fly.io** + **Neon PostgreSQL**.

## 1. Local Development Setup

```bash
# Verify pinned Ruby version (via asdf / .tool-versions)
ruby -v # ruby 3.4.13

# Install dependencies
bundle install

# Start local PostgreSQL 19 container (port 5432) and wait until healthy
docker compose up -d --wait

# Create and migrate development and test databases
bundle exec rake db:prepare

# Copy env template and set BGG_API_TOKEN (never commit .env)
cp .env.example .env

# Run fast tests, Selenium Chrome UI tests, and quality checks
bundle exec rake
bundle exec rake spec:ui
bundle exec rake quality:all

# Boot local server
bundle exec puma -p 9292
# Health check: curl http://localhost:9292/up -> ok
```

## 2. Fly.io + Neon PostgreSQL Deployment (`fra`)

Uses **Neon PostgreSQL Free Plan** (AWS `eu-central-1` Frankfurt, direct unpooled `DATABASE_URL`, scale-to-zero after 5 minutes idle) paired with a single sleeping **Fly.io** `shared-cpu-1x` (`256mb`) machine in `fra`.

```bash
# 1. Optional: verify the production container builds locally
docker build -t boardgames-voting:test .

# 2. Customize `app = "..."` in fly.toml if "boardgames-voting" is already taken globally,
#    then create the Fly app
fly apps create <your-app-name>

# 3. Create a Neon project in AWS eu-central-1 (Frankfurt) and copy the direct DATABASE_URL,
#    then set all required production secrets on Fly.io
fly secrets set \
  BGG_API_TOKEN="<your-bgg-api-token>" \
  DATABASE_URL="postgres://<neon-direct-connection-string>" \
  OPERATOR_ADDRESS="<your-postal-address>" \
  OPERATOR_CONTACT_EMAIL="<your-contact-email>" \
  OPERATOR_NAME="<your-full-name>" \
  SESSION_SECRET="$(ruby -rsecurerandom -e 'puts SecureRandom.hex(64)')"

# 4. Deploy a single machine (runs `bundle exec rake db:migrate` via release_command first)
fly deploy --ha=false

# 5. Verify health check
curl -i https://<your-app-name>.fly.dev/up
```

> `REQUIRE_SIGNUP_INVITE` defaults to `"true"` in [fly.toml](../fly.toml), so signups require a single-use invite code. Set `REQUIRE_SIGNUP_INVITE = "false"` only when opening public registration.

## 3. Single-Use Signup Invite Codes (Operations)

Each generated code (`XXXX-XXXX-XXXX`) is stored as a SHA-256 digest and can create **at most 1 account**. Because `auto_stop_machines = "stop"` sleeps the VM when idle, wake it with `/up` before running `fly ssh console`:

```bash
# Wake the sleeping VM, then generate 5 single-use invite codes and print them once
curl -sS https://<your-app-name>.fly.dev/up > /dev/null && \
  fly ssh console -C "bundle exec rake 'invites:generate[5]'"

# Check available vs used invite code counts
curl -sS https://<your-app-name>.fly.dev/up > /dev/null && \
  fly ssh console -C "bundle exec rake invites:status"

# Stream production logs
fly logs
```
