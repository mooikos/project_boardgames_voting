# Project Decisions & Living Specification

Last updated: 2026-12-09

## 1. Vision & Product Goals

- Build an iterative **Boardgames Voting** web app in **Ruby + Sinatra** where users compare two boardgames at a time (choosing left or right) to express personal preferences.
- **Reusable Pairwise Voting Engine**: Keep the "voting between two things" logic in completely separate, framework-agnostic Ruby classes (`lib/pairwise_voting/`) with zero Sinatra, Sequel, or boardgame coupling — applying YAGNI by avoiding premature gem packaging while keeping extraction into a gem trivial once a second project needs it.
- **Long-Term Goal**: Given a group of people joining a game-night session, recommend boardgames owned by attendees — not always picking the single highest-rated game, but **rotating across owned games** so multiple games get played and none are ignored.

## 2. Recorded Decisions

### Working Process
- Build in **micro-steps (1–3 small files at a time)** so every single change is easy to follow.
- **Explain design rationale & confirm before editing**: State the design idea and class responsibilities, list planned files, and wait for explicit approval before modifying files.
- **Diff & commit cadence**: Show the exact diff and explain each change after every micro-step, verify tests, and make a small, focused git commit.
- **Commented configuration**: Keep config/setup files cleanly commented with concise, generic category headers.
- Maintain living documentation (`AGENTS.md`, `docs/project-decisions.md`, `docs/setup-history.md`, and project-agnostic `docs/playbook/`) so work can always be resumed cleanly.

### Stack & Infrastructure
- **Ruby**: `3.4.13` via `asdf` (`.tool-versions`).
- **Web Framework**: Modular Sinatra (`sinatra` 4 + `puma`, server-rendered ERB, bespoke CSS & vanilla JS, zero Node build pipeline). Route groups live in Sinatra `register` extension modules under `app/routes/*.rb` (registered alphabetically in `app/web.rb`) with `<path>_<verb>` route helper names (`catalog_get`, `bgg_search_get`, `vote_get`, etc.).
- **Database**: Local PostgreSQL 19 via Docker Compose (`postgres:19`, port `5432`), accessed via **Sequel** (`sequel` + `pg`).
- **Primary Keys**: Standard PostgreSQL `BIGSERIAL` (`bigint`) primary keys with foreign keys.
- **Database Schema & Indexing**: Keep migrations and repository operations **database-agnostic** (standard Sequel types like `DateTime` rather than vendor-specific `"timestamptz"`, simple `#create` inserts rather than vendor-specific `ON CONFLICT` upserts, standard portable indexes without PostgreSQL-only `CONCURRENTLY`). Always bound repository list queries with sensible `limit:` / `offset:` defaults instead of unbounded `.all` calls. Keep initial tables minimal/YAGNI (`boardgames`: `id`, `bgg_id`, `name`, `thumbnail_url`, `image_url`, timestamps; `votes`: `voter_id`, `left_id`, `right_id`, `outcome`, `recorded_at`). Follow YAGNI on indexes (never add speculative or test-driven indexes) and maintain `docs/database-indexes.md` whenever queries or indexes change.
- **Deployment Target**: Fly.io (planned in Phase 4C, using `ENV["DATABASE_URL"]` and `GET /up` health check).
- **Testing**:
  - RSpec split into `spec:fast` (`rack-test` + unit specs), `spec:ui` (pure Selenium WebDriver + Chrome + lightweight Page Objects), and `spec:all`.
  - Endpoint specs split by route group (`spec/boardgames_voting/web/*_spec.rb`).
  - External boundaries mocked with verified `instance_double`s and single-step `expect(...).to receive(...).and_return(...)` (`EnforcedStyle: receive`).
  - External network calls blocked globally via `WebMock` (`allow_localhost: true`).
  - Test DB rows cleaned uniformly in `spec/support/database_helper.rb`.
- **Static Analysis & Debugging**: `rubocop` (+ `rubocop-rspec`, `rubocop-performance`, `rubocop-rake`, `rubocop-sequel`), `bundler-audit` (`rake quality:all`), and Ruby's `debug` gem. *(Skip `brakeman` since it is Rails-specific and does not apply to Sinatra; rely on RuboCop `Security/*` cops, `bundler-audit`, and Sinatra's `Rack::Protection`.)*

### Reusable `PairwiseVoting` Module (`lib/pairwise_voting/`)
- Kept as a clean, framework-agnostic plain Ruby module inside `lib/pairwise_voting/` + anonymized `spec/pairwise_voting/` (YAGNI: no `.gemspec` or separate local gem runner until a second project actually needs it).
- **Core Responsibilities (Phase 1)**:
  - `Matchup(left_id:, right_id:)` — pair shown to the voter.
  - `Vote(matchup:, outcome:)` — outcome recorded on a matchup (`:left` or `:right` today; designed to stay flexible for future non-preference outcomes like unknown/unplayed games while still enforcing at most **1 vote per pair**).
  - `PairSelector` — outcome-agnostic pair tracker & O(N) combinatory selector (`initialize(item_ids:, compared_pairs:)`, `#mark_compared(first_id, second_id)`, `#select`), returning `nil` when all pairs are handled and raising `InsufficientItemsError` / `InvalidVoteError` / `DuplicateVoteError`.
  - `Engine` — single entry-point facade (`initialize(item_ids:, votes:)`, `#next_matchup`, `#vote(matchup:, outcome:)`, `#rankings`), raising `UnknownOutcomeError` on unrecognized outcomes.
- **Planned Expansions (Phases 2–3)**:
  - Per-voter persistence scoped by `voter_id`.
  - Flexible outcomes (skip, unknown/unplayed one or either game) while keeping 1 vote per pair.
  - History inspection & edits (undo last vote, flip, remove + recalculate rankings).
  - Smarter matchup selection prioritizing items the voter has **not yet voted on / compared** (least-compared items first) so every game gets ranked quickly.
  - Pluggable scoring (e.g., Elo) if/when we want weighted ratings beyond simple `+1 / -1`.

### Boardgames Domain & BGG Integration
- **BGG is used strictly for game identity & entity data** (`bgg_id`, name, year published, player counts, playing time, image/thumbnail URLs, description).
- **Do NOT expect users to have a BoardGameGeek profile or collection.**
- Live BGG XML API2 (`/xmlapi2/search`, `/xmlapi2/thing`) supports `BGG_API_TOKEN` Bearer auth + HTTP 202 retry, paired with local XML fixture import (`db/seeds/bgg_sample_catalog.xml`) so dev and tests work offline.
- **Catalog & BGG Search Flow**:
  - `GET /catalog`: lists saved local boardgames.
  - `GET /catalog/new`: renders an empty BGG-powered search page (never calls BGG on load, no URL query persistence).
  - `GET /bgg/search?query=...`: server-side JSON proxy called by vanilla JS; keeps `BGG_API_TOKEN` secret, tags each hit with `in_catalog`, and returns `502` on BGG errors.
  - `POST /catalog`: fetches full details from BGG, fails explicitly (`404` when missing, `400` when non-numeric, `502` on BGG failure), and guards against stale-tab duplicates.
  - Canonical BGG links (`https://boardgamegeek.com/boardgame/<bgg_id>`, derived from `bgg_id` with no redundant DB column) are shown on every game display (search results, catalog, compare, rankings).
- **BGG XML API Compliance**:
  - Display the official "Powered by BGG" SVG logo (`public/images/powered-by-bgg-rgb.svg`, with `powered-by-bgg-reversed-rgb.svg` saved for dark backgrounds) linked to `https://boardgamegeek.com` in the global footer alongside canonical per-game links.
  - Keep requests polite and cached locally in PostgreSQL (and gate/rate-limit BGG proxy endpoints before public launch).
  - Never use BGG API data to train AI/LLM systems.
  - **Money-related features guardrail**: Re-verify BGG's XML API Terms of Use (`https://boardgamegeek.com/xmlapi/termsofuse`) and commercial licensing requirements before creating any money-related feature (donations, tips, ads, sponsorships, or paid plans).
- Shared catalog first; game ownership will be introduced cleanly in Phase 4B alongside group game-night sessions.

### Auth & UI/UX
- **Email + Password auth** (`bcrypt`, normalized unique emails, signed `HttpOnly` `SameSite=Lax` cookie session with ephemeral `SecureRandom.hex(64)` dev/test secret and mandatory `SESSION_SECRET` in production).
  - Public routes: `/up`, `/`, `/signup`, `/login`, `GET /catalog`.
  - Protected routes (`app.before(...)` + `require_login!` / `require_login!(json: true)`): `GET/POST /vote`, `GET /rankings`, `GET /catalog/new`, `POST /catalog`, and `GET /bgg/search` (`401` JSON).
- **Comparison UX**: Side-by-side cards with click buttons + keyboard shortcuts (`←` / `→` to prefer, `↓` / `s` to skip, `z` to undo last preference), plus `"Haven't played"` per card.
- **Undo & History UX**: Quick Undo bar on `/vote` undoes preference comparisons only (recalculating rankings and immediately re-showing that exact pair). Dedicated `/history` page in the top nav lists comparisons newest-first with a game filter, **Flip** (`A ↔ B`), and **Remove** actions that recalculate rankings automatically.
- **Copy & Rankings**: Use preference/comparison language ("Which would you rather play?", "Preferred A over B", "N comparison(s)") and display the numeric score on `/rankings`, while avoiding "wins/losses" and "win rate". Rankings page shows ranked preferences, uncompared games, and an Excluded / Haven't Played section with one-click Restore.

## 3. Micro-Step Rebuild Roadmap

- [x] **Phase 0**: Clean git reset (archived prior files to gitignored `backup/`), fresh blueprint (`AGENTS.md`, `docs/project-decisions.md`).
- [x] **Phase 1**: Bootable **Boardgames Voting** Sinatra app, `lib/pairwise_voting/` (`Matchup`, `Vote`, `Rating`, `PairSelector`, `Engine`), pure Selenium WebDriver + Page Objects UI suite, RuboCop + `bundler-audit` + `debug`, and extractable `docs/playbook/`.
- [x] **Phase 2**: Docker PostgreSQL 19, thread-safe memoized Sequel pooling, 4 database-agnostic migrations + `docs/database-indexes.md`, `Boardgames`/`Users`/`Votes` repositories, `bcrypt` auth & route protection, live BGG XML API2 client/parser + Catalog JS flow + official "Powered by BGG" logo, and per-page/per-flow Selenium Chrome UI specs.
- [ ] **Phase 3**: Sinatra web app — Compare, Quick Undo, Personal Rankings, Comparison History, Catalog & BGG lookup (Steps 3.1–3.7).
- [ ] **Phase 4B**: Game ownership (users mark which catalog games they own) + Group game-night sessions with a group play log and fair rotation recommender (ranked shortlist + reasons like "Loved by group" / "Not played in a while").
- [ ] **Phase 4C**: Fly.io deployment (`Dockerfile`, `fly.toml`, production env/session hardening, release migration command).
