# Project Decisions & Living Specification

Last updated: 2026-12-15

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
- Maintain living documentation (`AGENTS.md`, `docs/project-decisions.md`, `docs/setup-history.md`, `docs/database-indexes.md`, `docs/domain-entities.md`) and loop reusable methodology/Ruby learnings back to the centralized playbook (`/Users/massimiliano.devivo/projects/_me/project_personal_ruby_playbook`) so work can always be resumed cleanly.

### Stack & Infrastructure
- **Ruby**: `3.4.13` via `asdf` (`.tool-versions`).
- **Web Framework**: Modular Sinatra (`sinatra` 4 + `puma`, server-rendered ERB, minimal bespoke CSS & vanilla JS, zero Node build pipeline). Route groups live in Sinatra `register` extension modules under `app/routes/*.rb` (`bgg`, `boardgames`, `rankings`, `sessions`, `users`, `votes`), registered alphabetically in `app/web.rb` (with `enable :method_override` for `DELETE` / `PATCH` forms), with `<path>_<verb>` route helper names (`boardgames_get`, `boardgames_new_get`, `bgg_search_get`, `votes_new_get`, `sessions_delete`, etc.). See `docs/domain-entities.md` for the complete resource and projection map.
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
  - `PairSelector` — outcome-agnostic pair tracker & O(N) least-compared selector with composable clauses (`initialize(item_ids:, compared_pairs:, excluded_ids:)`, `#mark_compared(first_id, second_id)`, `#exclude(item_id)`, `#select`), returning `nil` when all pairs are handled and raising `InsufficientItemsError` / `InvalidVoteError` / `DuplicateVoteError`.
  - `Engine` — single entry-point facade (`initialize(item_ids:, votes:, excluded_item_ids:)`, `#excluded_item_ids`, `#next_matchup`, `#vote(matchup:, outcome:)`, `#rankings` scoring `:left`/`:right` as `+1 / 0` with `comparisons += 1` and `:skip` as `0 / 0`), raising `UnknownOutcomeError` on unrecognized outcomes.

### Boardgames Domain & BGG Integration
- **BGG is used strictly for game identity & entity data** (`bgg_id`, name, year published, player counts, playing time, image/thumbnail URLs, description).
- **Do NOT expect users to have a BoardGameGeek profile or collection.**
- Live BGG XML API2 (`/xmlapi2/search`, `/xmlapi2/thing`) supports `BGG_API_TOKEN` Bearer auth + HTTP 202 retry, paired with local XML fixture import (`db/seeds/bgg_sample_catalog.xml`) so dev and tests work offline.
- **Boardgames Catalog & BGG Search Flow**:
  - `GET /` redirects to `/boardgames`.
  - `GET /boardgames`: lists saved local boardgames.
  - `GET /boardgames/new`: renders an empty BGG-powered search page (never calls BGG on load, no URL query persistence).
  - `GET /bgg/search?query=...`: server-side JSON proxy called by vanilla JS; keeps `BGG_API_TOKEN` secret, tags each hit with `in_catalog`, and returns `502` on BGG errors.
  - Search-only filters (on `/boardgames/new` & `/bgg/search`, not on local `/boardgames`):
    - **Exclude expansions** (enabled by default; disabled only when `exclude_expansions=false`): BGG `/xmlapi2/search` has no exclusion parameter and `type=boardgame` still includes expansions, so `Bgg::Client#search` performs two lightweight calls (`type=boardgame` minus `type=boardgameexpansion` IDs).
    - **Release year range (`min_year` & `max_year`)**: optional backend integer bounds (no backend default; `400` JSON if invalid or `min_year > max_year`), excluding undated hits while a year bound is active. The `/boardgames/new` form defaults `min_year` to `2000` (clearable for classics) and leaves `max_year` blank.
  - `POST /boardgames`: fetches full details from BGG, fails explicitly (`404` when missing, `400` when non-numeric, `502` on BGG failure), and guards against stale-tab duplicates.
  - Canonical BGG links (`https://boardgamegeek.com/boardgame/<bgg_id>`, derived from `bgg_id` with no redundant DB column) are shown on every game display (search results, boardgames, votes, rankings).
- **BGG XML API Compliance**:
  - Display the official "Powered by BGG" SVG logo (`public/images/powered-by-bgg-rgb.svg`, with `powered-by-bgg-reversed-rgb.svg` saved for dark backgrounds) linked to `https://boardgamegeek.com` in the global footer alongside canonical per-game links.
  - Keep requests polite and cached locally in PostgreSQL (and gate/rate-limit BGG proxy endpoints before public launch).
  - Never use BGG API data to train AI/LLM systems.
  - **Money-related features guardrail**: Re-verify BGG's XML API Terms of Use (`https://boardgamegeek.com/xmlapi/termsofuse`) and commercial licensing requirements before creating any money-related feature (donations, tips, ads, sponsorships, or paid plans).
- Shared catalog first; game ownership will be introduced cleanly in Phase 4B alongside group game-night sessions.

### Auth & UI/UX
- **Email + Password auth** (`bcrypt`, normalized unique emails, signed `HttpOnly` `SameSite=Lax` cookie session with ephemeral `SecureRandom.hex(64)` dev/test secret and mandatory `SESSION_SECRET` in production).
  - Public routes: `/up`, `/`, `GET /boardgames`, `/users/new`, `POST /users`, `/sessions/new`, `POST /sessions`, `DELETE /sessions`.
  - Protected routes (`app.before(...)` + `require_login!` / `require_login!(json: true)`): `GET /votes`, `GET /votes/new`, `POST /votes`, `GET /votes/:id/edit`, `PATCH /votes/:id`, `DELETE /votes/:id`, `GET /rankings`, `POST /users/me/unplayed`, `DELETE /users/me/unplayed/:boardgame_id`, `GET /groups`, `GET /groups/new`, `POST /groups`, `GET /groups/:id`, `POST /groups/:group_id/memberships`, `DELETE /groups/:group_id/memberships/:user_id`, `GET/POST/DELETE /groups/:group_id/invitations`, `GET/DELETE /users/me/group_invitations`, `GET /boardgames/new`, `POST /boardgames`, and `GET /bgg/search` (`401` JSON).
- **Styling & JS**: Minimal **Tabletop Warm** bespoke CSS (`public/stylesheets/app.css`, warm linen canvas, serif headings, terracotta accents) and tiny vanilla JS files (`auto_submit.js`, `boardgames_new.js`, `confirm_forms.js`, `preserve_scroll.js`).
- **Comparison UX & Per-User Unplayed Games**:
  - Side-by-side cards on `/votes/new` with prefer (`outcome=left|right`), **Skip this pair** (`outcome=skip`, persisted per-user with `score +0, comparisons +0`), and **Haven't played** (`POST /users/me/unplayed`, backed by per-user `users_unplayed` table).
  - Clicking **Haven't played** always shows a confirmation prompt explaining consequences and atomically marks the game unplayed while deleting that user's prior votes involving that game.
  - `GET /rankings` hides uncompared games, links comparison counts directly to filtered `/votes?boardgame_id=...`, offers a `"Re-enable boardgames"` jump button, and renders a separate `"Haven't played"` section with a scroll-preserving **"Now played"** button (`DELETE /users/me/unplayed/:boardgame_id`) and a one-time restore notice.
- **Vote History & Edits (No Quick Undo)**: Keep `/votes/new` focused without a Quick Undo bar. Users inspect and change their own past votes via RESTful `/votes` (`GET /votes` with top-20 pagination, auto-submitting boardgame filter, scannable outcome pills, Edit & quick confirmed Delete; `GET /votes/:id/edit`, `PATCH /votes/:id`, `DELETE /votes/:id`), recalculating `/rankings` automatically.
- **Per-User BGG Search Rate Limiting**: `GET /bgg/search` enforces a thread-safe per-user sliding-window limit (`Bgg::RateLimiter`, 15 searches / 60s), returning `429` JSON + `Retry-After` without calling BGG.
- **Game Groups & Group Rankings**:
  - Flat member permissions across `groups`, `group_memberships`, `group_invitations`, and `group_events` (logging `invited`, `accepted`, `declined`, `canceled`, `left`, `removed`); private group routes return `404` to non-members and deleting the last member deletes the empty group.
  - Display-name search invitations (`Users::Repository#search_by_display_name`, database-agnostic `LOWER(display_name) LIKE ?`) exposed via RESTful `/groups/:group_id/invitations` (pending invites + group activity history), `/groups/:group_id/invitations/new` (search & send invites), and `/users/me/group_invitations` (invitee inbox with async refresh hint), with pure RESTful acceptance via `POST /groups/:group_id/memberships`.
  - Dedicated Group Game Recommender subpage (`GET /groups/:group_id/recommender`, separate from `GET /groups/:id` Members & Invitations details): stateless participant checkboxes (all checked by default — toggle off whoever isn't joining; scoring and ownership run strictly over selected participants), `"Owned by participants only"` ON by default with a warm reminder callout linking to `/boardgames`, collapsible `"Scoring weights"` sliders (`NormalizedPreferenceSumRule` + bidirectional `UnplayedMembersRule`), `?` scoring help popover (`_recommender_help.erb`), and shared `Boardgames::MetadataFilter` (players, max duration, complexity) with clean minimal GET URLs (`clean_filter_forms.js`).
  - Top navbar displays a compact pending-invitations count badge beside `Groups` whenever the signed-in user has ≥ 1 pending incoming invitation (`pending_invitations_count` memoized per request).
  - Game ownership (`users_owned`, `POST /users/me/owned`, `DELETE /users/me/owned/:boardgame_id`) toggled via lightweight auto-submitting checkboxes on `/boardgames` (hidden when signed out) with a right-aligned `"Show only owned by me (N)"` filter; ownership is strictly a filter and never alters preference scores.
  - Cached BGG `/xmlapi2/thing?stats=1` gameplay metadata (`min_players`, `max_players`, `min_playtime`, `max_playtime`, `complexity`) stored on `boardgames` on import, backfillable in batches of 20 via `bundle exec rake bgg:backfill_metadata`, displayed as calm `.meta-chip` pills, and powering `Boardgames::MetadataFilter` on both `/rankings` and `/groups/:group_id/recommender`.
  - Fair, composable weighted `Groups::Ranker` (`NormalizedPreferenceSumRule`, `UnplayedMembersRule`, `ScoringWeights`): full scoring formulas, worked examples, and extension hooks live in [docs/scoring.md](scoring.md).
- **Page Objects as Living Design Documentation**: Structure `spec/ui/page_objects/*.rb` with clear `# Elements`, `# Actions`, and `# Queries` sections using plain domain-level element/action names so each Page Object documents the screen's UI contract.
- **Pair Selection (Swiss-Style Similar-Score Pairing)**: `PairwiseVoting::PairSelector` picks the least-compared active item first (so new/uncompared items surface immediately), then picks its uncompared partner with the closest current score (ties broken by fewest comparisons), helping rankings converge faster.
- **Production Database & Hosting**:
  - External **Neon PostgreSQL Free Plan** (AWS `eu-central-1` Frankfurt, direct `DATABASE_URL` stored as a Fly secret, automatic scale-to-zero after 5 minutes idle) with Sequel `:connection_validator` (`30s` timeout) for seamless reconnects on cold wakeups.
  - **Fly.io** (`fly.toml`, multi-stage non-root `ruby:3.4.13-slim` `Dockerfile`, `config/puma.rb` single-process `5` threads matching `DB_POOL_SIZE`, `shared-cpu-1x` `256mb` VM in `fra`, `auto_stop_machines = "stop"`, `force_https = true`, concurrency caps `soft_limit = 20` / `hard_limit = 25`, `/up` health check, `release_command = "bundle exec rake db:migrate"`).
- **Production Security Hardening**:
  - Edge Rack middlewares in `config.ru`: `Security::RequestBodyLimiter` (64 KB max body, `413` on overflow) and bounded `Security::IpRateLimiter` (auth `10/60s`, writes & `/bgg/search` `60/60s`, global `120/60s`, `max_keys: 10_000` eviction, trusts `Fly-Client-IP` in production, exempts `/up` & static assets).
  - `Rack::Protection::AuthenticityToken` CSRF enforcement across all environments (with `<%= csrf_input %>` on every HTML form and `<meta name="csrf-token">` for JS-generated forms), `secure: production?` session cookies, restrictive security headers & strict CSP (`default-src 'self'; img-src 'self' https://cf.geekdo-images.com data:; object-src 'none'; base-uri 'self'; frame-ancestors 'none'; form-action 'self'`), and field length limits (`display_name` 80, `email` 254, `password` 72 bytes for bcrypt, `group.name` 100).
  - Single-use registration invite codes (`signup_invite_codes` storing SHA-256 digests, gated via `REQUIRE_SIGNUP_INVITE=true` in production, minted via `rake invites:generate[N]`).
- **Copy & Rankings**: Use preference/comparison language ("Which would you rather play?", "Preferred A over B", "N comparison(s)") and display the numeric score on `/rankings` and `/groups/:group_id/recommender`, while avoiding "wins/losses" and "win rate".

## 3. Micro-Step Rebuild Roadmap

- [x] **Phase 0**: Clean git reset (archived prior files to gitignored `backup/`), fresh blueprint (`AGENTS.md`, `docs/project-decisions.md`).
- [x] **Phase 1**: Bootable **Boardgames Voting** Sinatra app, `lib/pairwise_voting/` (`Matchup`, `Vote`, `Rating`, `PairSelector`, `Engine`), pure Selenium WebDriver + Page Objects UI suite, RuboCop + `bundler-audit` + `debug`, and extractable `docs/playbook/`.
- [x] **Phase 2**: Docker PostgreSQL 19, thread-safe memoized Sequel pooling, 4 database-agnostic migrations + `docs/database-indexes.md`, `Boardgames`/`Users`/`Votes` repositories, `bcrypt` auth & route protection, RESTful `/boardgames`, `/votes`, `/users`, `/sessions` routes + `docs/domain-entities.md`, live BGG XML API2 client/parser + JS search flow + official "Powered by BGG" logo, and per-page/per-flow Selenium Chrome UI specs.
- [x] **Phase 3**:
  - [x] Minimal **Tabletop Warm** CSS styling across all pages.
  - [x] BGG search filters on `/boardgames/new` & `/bgg/search` (`exclude_expansions` default on + `min_year`/`max_year` range with frontend default `min_year=2000`) + per-user `Bgg::RateLimiter`.
  - [x] Per-user `:skip` & `users_unplayed` (`/users/me/unplayed`, always-confirm deleting prior votes for that user & game, `/rankings` hiding uncompared games + jump button + scroll-preserving `"Now played"` + restore notice + filtered `/votes` links).
  - [x] Per-user comparison history & vote editing (`GET /votes` paginated + auto-submit boardgame filter + quick Delete, `GET /votes/:id/edit`, `PATCH`/`DELETE /votes/:id`, composite index `votes (voter_id, recorded_at, id)`).
  - [x] Simple, composable O(N) least-compared pair selection in `PairwiseVoting::PairSelector`, `+1 / 0` scoring, and `spec/ui/{page_objects,pages,flows}/`.
- [ ] **Phase 4B — Game Groups, Flexible Group Rankings & Game Nights**:
  - [x] Game groups (`groups`, `group_memberships`, `group_invitations`) with flat member permissions, display-name user search invites, async `/users/me/group_invitations` page (with refresh hint), pure RESTful acceptance (`POST /groups/:group_id/memberships`), and member removal/leave (`DELETE /groups/:group_id/memberships/:user_id`).
  - [x] Flexible, composable weighted `Groups::Ranker` summing member scores across boardgames compared by at least 1 group member while keeping `"Haven't played"` games visible (with member comparison / haven't-played context), extensible with weighted conditions later.
  - [ ] Game ownership (users mark which catalog games they own) + Group game-night sessions with play log and fair rotation recommender.
- [x] **Phase 4C — Security Hardening & Fly.io Deployment**:
  - [x] Append-only `group_invitation_events` history (`invited`, `accepted`, `declined`, `canceled`) logged atomically and shown on `/groups/:group_id/invitations`.
  - [x] Bounded, memory-capped per-IP rate-limiting Rack middleware (strict on `/sessions` & `/users`, moderate on writes & `/bgg/search`, global ceiling; trusts `Fly-Client-IP` in production, exempts `/up` & static assets).
  - [x] CSRF protection (`Rack::Protection::AuthenticityToken`), security headers (strict CSP, `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`), `Secure` session cookies in production, 64KB request body cap, and input length limits (including 72-byte `bcrypt` password cap and 100-char group name cap).
  - [x] Single-use registration invite codes (`signup_invite_codes` storing SHA-256 digests + `used_by_user_id`), optional `REQUIRE_SIGNUP_INVITE=true` gate on `/users/new` & `POST /users`, and `rake invites:generate[N]` CLI task.
  - [x] Fly.io + Neon production packaging (`Dockerfile`, `.dockerignore`, `config/puma.rb`, `fly.toml` with concurrency limits, `/up` healthcheck, `release_command` for migrations, `256mb` single VM, Sequel `:connection_validator`, and `docs/setup-history.md`).
- [x] **Phase 4D — Post-Launch UX, Swiss Pairing, Fair Group Scoring, Group Structure & Page Objects Refactor**:
  - [x] Swiss-style similar-score partner selection in `PairwiseVoting::PairSelector` & `Engine`.
  - [x] Shared zero-JS `<details>` `?` help popover (`_voting_help.erb`) on `/votes/new`, `/votes`, and `/rankings`; 3-tier visual distinction on `/votes/new` (Vote / Mark unplayed / View on BGG); plain-English copy & UTC timestamps on `/votes`; consistent `"Unplayed games"` / `"Include again"` terminology on `/rankings`; clearer release-year hint on `/boardgames/new`.
  - [x] Rename `group_invitation_events` → `group_events` (`010` migration) with `target_user_id` and record `left` & `removed` actions.
  - [x] Dedicated `Routes::GroupRankings` (`GET /groups/:group_id/rankings`) subpage using ranking-wide `min_comparisons` normalized scoring (`NormalizedPreferenceSumRule`, extensible with `more_votes_bonus`, configurable weights, and future `/groups/:id/game_session` attendee subsets), RESTful `GET /groups/:group_id/invitations/new`, and `.page-header` right-aligned action buttons.
  - [x] Refactor all 16 `spec/ui/page_objects/*.rb` (and matching `spec/ui/{pages,flows}/*.rb`) into living UI design documentation (`# Navigation`, `# Elements`, `# Actions`, `# Queries` with clear domain-level element/action names and shared `BasePage` helpers).
- [x] **Phase 4E — Game Ownership, Cached BGG Metadata & Stateless Group Game Recommender**:
  - [x] Game ownership (`011_create_users_owned.rb`, `UsersOwned::Repository`, `Routes::UsersOwned`) with lightweight per-row `"Owned"` checkboxes and right-aligned `"Show only owned by me (N)"` filter on `/boardgames` (hidden when signed out; strictly a filter, never alters scores).
  - [x] Cached BGG `stats=1` gameplay metadata (`012_add_bgg_metadata_to_boardgames.rb`, `Bgg::Metadata`, `Bgg::Client#fetch_games` batching by 20, `rake bgg:backfill_metadata`) displayed as calm `.meta-chip` pills with inline `BGG ↗` links.
  - [x] Pure Ruby `Boardgames::MetadataFilter` + shared `_metadata_filters.erb` + `clean_filter_forms.js` (omitting blank/default query params) powering personal `/rankings` filters and the Group Game Recommender (`Routes::GroupRecommender`, `GET /groups/:group_id/recommender`) with participant-only scoring and default `"Owned by participants only"` ON + warm reminder callout.
- [ ] **Phase 5 (Future)**: Play-history log & fair rotation recommender, configurable user scoring weights (`comparisons_score`, `unplayed_count`, `more_votes_bonus`, `game_complexity`), and optional BGG category filters.
