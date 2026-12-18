# AGENTS.md — Working Notes & Session Handoff

## Working Agreements (MUST FOLLOW)

1. **Always confirm before file changes & explain the design idea**: Before proposing any new files or edits, explain the design rationale and class responsibilities, list the exact 1–3 small files, and wait for explicit go-ahead. Always use targeted edits (`edit_file`) on existing files rather than full-file overwrites so diffs stay crisp.
2. **Micro-step cadence with diff review**: Work in small, easy-to-follow steps (1–3 files at a time). After each step, run relevant tests, show the exact `git diff` (or new file summary) with a clear explanation, and make a focused git commit so the full history is easy to follow.
3. **Comment config/setup files clearly**: Add concise, generic comments above entries or categories in configuration/setup files explaining what each group is for.
4. **Drive iteratively with questions**: Keep proposing focused design questions (via multiple-choice where helpful) whenever a design choice arises.
5. **Always record technical decisions in `AGENTS.md` and docs**: Every time we agree on a technical detail, naming rule, testing convention, or architecture choice, update `AGENTS.md` and `docs/project-decisions.md` (plus `docs/setup-history.md` when setup/commands change, `docs/database-indexes.md` whenever adding/changing database queries or indexes, and `docs/domain-entities.md` whenever adding or reshaping domain entities, projections, or route groups) so work can always be resumed cleanly.
6. **Maintain the extractable playbook (`docs/playbook/`)**: Whenever we adopt a new reusable methodology habit, Ruby/tooling choice, or testing pattern, update the relevant topic file under `docs/playbook/methodology/` (strictly language-agnostic) or `docs/playbook/ruby/` (Ruby-specific). Keep everything inside `docs/playbook/` strictly **project-agnostic** and **rationale-focused** (explain *why* choices are made rather than hardcoding stale versions/magic values) so the folder can be copied or extracted into other projects as-is.
7. **Keep Ruby code explicit, modern, and readable**:
   - Use modern Ruby shorthand keyword/hash syntax (`matchup:`, `outcome:`, `compared_pairs:`) instead of `matchup: matchup`.
   - Prefer explicit `if / else / end` over ternary `? :` operators, avoid lambdas (`-> { ... }` / `lambda`) in favor of explicit named methods (`def` / `method(:name)`), avoid multi-value array returns, and avoid mutating passed-in hash/array arguments (return fresh data instead).
   - Use plain, everyday English names (e.g., `results`, `first_element_id`, `first_element_index`) rather than overly sophisticated or abbreviated identifiers.
   - Raise explicit custom domain errors (`UnknownOutcomeError`, `InvalidVoteError`, `DuplicateVoteError`, `InsufficientItemsError`) on invalid actions instead of silently coercing or returning booleans.
8. **Testing conventions**:
   - Prefer **sociable unit tests** inside the domain (use real fast in-memory collaborators like `PairSelector` and real `Data.define` value objects; mock only external boundaries like HTTP APIs or clocks using verified `instance_double`s).
   - For external boundary mocks, prefer single-step `expect(...).to receive(...).and_return(...)` (`RSpec/MessageSpies: EnforcedStyle: receive`, `RSpec/StubbedMock: Enabled: false`) rather than duplicating setup across `allow` + `have_received`.
   - Keep **browser UI tests** black-box (assert visible browser behavior via Page Objects, never internal Ruby domain objects), organized into `spec/ui/page_objects/` (Page Objects acting as living UI design documentation grouped into `# Navigation`, `# Elements`, `# Actions`, `# Queries` with domain element names), `spec/ui/pages/` (1 spec per rendered route), and `spec/ui/flows/` (multi-page user journeys) — always add or update page/flow specs whenever adding a new page or user flow. Give every Page Object a `PATH` and `HEADING` constant so specs assert page transitions via `BasePage#loaded?` (`expect(next_page).to be_loaded`).
   - Match `subject` 1-to-1 with class names (`subject(:pair_selector)`), decouple endpoint/page tests by preparing initial state directly, split endpoint specs 1-to-1 by route group (`spec/boardgames_voting/web/*_spec.rb`), and avoid chaining navigation with queries (`page.visit` then `page.entries`).
   - Clean test DB tables uniformly in `spec/support/database_helper.rb` (no `:db` / `:ui` tags).
   - Block all external network calls globally via `WebMock.disable_net_connect!(allow_localhost: true)` in `spec/spec_helper.rb`, and inject a lightweight `sleeper:` callable for retry specs (Timecop only affects `Time.now`, not `Kernel#sleep`).

## Architecture & Hard Boundaries

- **Reusable Pairwise Voting Module**: `lib/pairwise_voting/` (`PairwiseVoting`) is a plain, framework-agnostic Ruby library kept completely isolated inside `lib/pairwise_voting/` + `spec/pairwise_voting/` (no premature gem packaging — easy to extract into a gem when a second project exists).
  - **NEVER** leak Sinatra, PostgreSQL/Sequel, or boardgame domain concepts into `lib/pairwise_voting/`.
  - **Responsibilities**:
    - `Matchup(left_id:, right_id:)` — pair shown to the voter.
    - `Vote(matchup:, outcome:)` — pair-level outcome recorded on a matchup (`:left`, `:right`, or `:skip`, allowing at most 1 vote per pair).
    - `PairSelector` — outcome-agnostic pair tracking & O(N) least-compared + Swiss-style similar-score selection (`initialize(item_ids:, compared_pairs:, excluded_ids:)`, `#mark_compared(first_id, second_id)`, `#exclude(item_id)`, `#select(scores: {})` prioritizing least-compared active items, then closest-scored uncompared partners with fewest-comparison tiebreak and randomized left/right placement).
    - `Engine` — single entry-point facade (`initialize(item_ids:, votes:, excluded_item_ids:)`, `#excluded_item_ids`, `#next_matchup`, `#vote(matchup:, outcome:)`, `#rankings` using `+1 / 0` scoring), raising `UnknownOutcomeError` on unrecognized outcomes.
  - Keep `spec/pairwise_voting/` anonymized (generic `item_a`, `item_b`, `voter_1` IDs).
- **Web Stack**: Project/app name is **Boardgames Voting**. Ruby `3.4.13` (via `asdf` / `.tool-versions`), modular Sinatra (`BoardgamesVoting::Web < Sinatra::Base`), Sequel + `pg` against local Docker PostgreSQL 19 (port `5432`, `BIGSERIAL` PKs), ERB + minimal **Tabletop Warm** CSS (`public/stylesheets/app.css`) + minimal vanilla JS (`auto_submit.js`, `boardgames_new.js`, `clean_filter_forms.js`, `confirm_forms.js`, `preserve_scroll.js`; no Node/build pipeline).
  - **Modular route organization**: Split route groups into Sinatra `register` extension modules under `app/routes/*.rb` (`bgg`, `boardgames`, `group_invitations`, `group_memberships`, `group_recommender`, `groups`, `rankings`, `sessions`, `users`, `users_group_invitations`, `users_owned`, `users_unplayed`, `votes`), registered alphabetically in `app/web.rb` (with `WebDependencies`, `GET /` redirecting to `/boardgames`, `GET /up`, and `enable :method_override` for `DELETE` / `PATCH` forms in `app/web.rb`), with route helper names matching `<path>_<verb>` (`users_new_get`, `users_post`, `users_me_group_invitations_get`, `users_me_group_invitations_delete`, `users_me_owned_post`, `users_me_owned_delete`, `users_me_unplayed_post`, `users_me_unplayed_delete`, `sessions_new_get`, `sessions_post`, `sessions_delete`, `boardgames_get`, `boardgames_new_get`, `boardgames_post`, `bgg_search_get`, `groups_get`, `groups_new_get`, `groups_post`, `groups_show_get`, `groups_recommender_get`, `groups_memberships_post`, `groups_memberships_delete`, `groups_invitations_get`, `groups_invitations_new_get`, `groups_invitations_post`, `groups_invitations_delete`, `votes_get`, `votes_new_get`, `votes_post`, `votes_edit_get`, `votes_patch`, `votes_delete`, `rankings_get`). Protect routes via Sinatra `app.before(...)` filters placed directly above each path block calling `require_login!` (HTML redirect to `/sessions/new`) or `require_login!(json: true)` (`401` JSON for `/bgg/search`). Public routes: `/up`, `/`, `GET /boardgames`, `/users/new`, `POST /users`, `/sessions/new`, `POST /sessions`, `DELETE /sessions`. Keep `docs/domain-entities.md` in sync with all entities, projections, and routes.
  - **Database-agnostic schemas & bounded queries**: Keep migrations and repository operations database-agnostic (standard Sequel types like `DateTime`, plain `#insert` over vendor-specific `ON CONFLICT` / `"timestamptz"`). Always bound list queries with sensible pagination defaults (`Boardgames::Repository#all(limit: DEFAULT_LIMIT, offset: 0)`). Share one thread-safe memoized Sequel pool per process (`Database.connection` guarded by `Mutex`, bounded `DB_POOL_SIZE`). Follow YAGNI on indexes (never add speculative or test-driven indexes) and keep `docs/database-indexes.md` in sync with every query/index change.
- **Domain Rules**:
  - Votes/comparisons are strictly per-user (`voter_id` = `users.id`).
  - **One pairwise comparison per pair** per user (`allow_repeat: false` default).
  - **UI copy**: Talk about **preferences**, **comparisons**, and numeric **score** — avoid "wins/losses" or "win rate" in user-facing views.
  - **BoardGameGeek (BGG)**:
    - Used strictly as boardgame **identity & entity metadata** (`bgg_id`, title, thumbnail/image today; additional metadata added via migrations only when needed).
    - Do **not** assume users have a BGG profile or BGG collection.
    - Canonical BGG links (`Bgg.game_url(bgg_id)` → `https://boardgamegeek.com/boardgame/<id>`) are derived from `bgg_id` (no extra DB column) and shown on every game result (BGG search, catalog, vote, rankings).
    - Boardgames routes: `GET /boardgames` (local saved list), `GET /boardgames/new` (empty JS-powered BGG search page, never calling BGG on load), `GET /bgg/search?query=...` (JSON proxy keeping `BGG_API_TOKEN` server-side, tagging `in_catalog`, `502` on BGG errors), and `POST /boardgames` (fetches details from BGG, `404` if missing / `400` if non-numeric / `502` on BGG failure, idempotent redirect on stale-tab duplicate).
    - Supports `BGG_API_TOKEN` for live XML API2 calls plus local XML fixtures for offline dev/testing.
    - **BGG API Compliance**: Keep the official "Powered by BGG" logo (`public/images/powered-by-bgg-rgb.svg`, plus `powered-by-bgg-reversed-rgb.svg` for dark backgrounds) linked to `https://boardgamegeek.com` in the global footer, cache game metadata locally in PostgreSQL, never use BGG data for AI/LLM training, and **re-verify BGG XML API Terms of Use (`https://boardgamegeek.com/xmlapi/termsofuse`) before adding any money-related feature** (donations, tips, ads, sponsorships, or paid plans).
  - **Future Long-Term Goal**: Group game-night sessions recommending from games owned by attendees, balancing group preferences with play-history rotation so less-recently-played / unplayed games get rotated in.

## Environment & Commands

- Ruby is managed via `asdf` (`~/.asdf/shims/bundle`, Ruby `3.4.13`).
- Commands:
  - Start Postgres: `docker compose up -d --wait`
  - Prepare & migrate DBs: `bundle exec rake db:prepare`
  - Run fast test suite: `bundle exec rake`
  - Run Selenium Chrome UI suite: `bundle exec rake spec:ui` (`HEADLESS=0` to watch live)
  - Run full test suite: `bundle exec rake spec:all`
  - Run quality checks: `bundle exec rake quality:all` (`quality:lint` for RuboCop, `quality:audit` for `bundler-audit`)
  - Backfill cached BGG metadata: `bundle exec rake bgg:backfill_metadata`
  - Run local web server: `bundle exec puma -p 9292`

## Current Progress

- **Phase 0** (Done): Clean git reset (`backup/` archived & gitignored), fresh blueprint (`AGENTS.md`, `docs/project-decisions.md`).
- **Phase 1** (Done — Outside-In TDD):
  - Bootable Sinatra app (**Boardgames Voting**: `config.ru`, `/`, `/vote`, `/rankings`) delegating all voting, pair selection, and ranking logic to `lib/pairwise_voting/`.
  - `PairwiseVoting` (`Matchup`, `Vote`, `Rating`, `PairSelector`, `Engine`) with combinatory O(N) uncompared-pair selection, flexible `Vote(matchup:, outcome:)`, custom errors, and anonymized specs.
  - Pure Selenium WebDriver + lightweight Page Objects UI suite (`rake spec:ui`).
  - Static analysis & debugging (`rubocop` + performance/rake/rspec/sequel, `bundler-audit`, `debug`, Puma `8.1.4`, `rake quality:all`).
  - Extractable, project-agnostic playbook in `docs/playbook/`.
- **Phase 2** (Done):
  - Docker PostgreSQL 19, thread-safe memoized `Database.connection` (`Mutex` + `DB_POOL_SIZE`), `db:*` Rake tasks, `dotenv/load` in `config.ru`, and 4 database-agnostic migrations (`users`, `boardgames`, `votes`, query indexes documented in `docs/database-indexes.md`).
  - `Boardgames::Repository` (bounded `#all`, `#find_by_bgg_id`, `#filter_existing_bgg_ids`, `#create`), `Users::Repository`, and per-user `Votes::Repository`.
  - Modular `app/routes/*.rb` (`bgg`, `boardgames`, `rankings`, `sessions`, `users`, `votes`), `bcrypt` auth (`/users/new`, `/sessions/new`, `DELETE /sessions`, signed `HttpOnly` cookie with ephemeral `SecureRandom` dev/test secret), `before` + `require_login!(json:)` route protection, and living `docs/domain-entities.md`.
  - Boardgames catalog + `/bgg/search` JSON proxy + `public/javascripts/boardgames_new.js`, `WebMock`, `Bgg::Client` + `Bgg::Parser`, `502` BGG error handling, canonical `Bgg.game_url(bgg_id)` links across all views, and official "Powered by BGG" SVG footer logo.
  - Black-box Selenium Chrome UI specs + `BasePage#loaded?` covering `/votes/new`, `/rankings`, `/boardgames`, `/boardgames/new` (live JS search-and-add), and `/users/new` + `/sessions/new` + `DELETE /sessions`.
- **Phase 3 (Done)**:
  - Minimal **Tabletop Warm** CSS (`public/stylesheets/app.css`) applied across all views.
  - BGG search filters on `/boardgames/new` & `/bgg/search`: `exclude_expansions` (default `true`, subtracting `type=boardgameexpansion` IDs) + optional `min_year` & `max_year` range filters (frontend defaults `min_year=2000`, excluding undated hits when a year bound is active) + Selenium UI specs.
  - Per-user `:skip` outcome in `PairwiseVoting::Engine` & `POST /votes`, plus per-user `users_unplayed` table (`005_create_users_unplayed.rb`), `UsersUnplayed::Repository`, `POST /users/me/unplayed` (always-confirm via `confirm_forms.js`, atomically deleting that user's prior votes for that game), `DELETE /users/me/unplayed/:boardgame_id` (preserving scroll via `preserve_scroll.js` and showing a one-time restore notice), and `/rankings` (hiding uncompared games, jump button to `"Haven't played"` / `"Now played"`).
  - Per-user comparison history & vote editing: `Votes::RecordedVote`, `GET /votes` (paginated top-20 list with scannable outcome pills, boardgame filter, Edit & quick confirmed Delete), `GET /votes/:id/edit`, `PATCH /votes/:id` (flip / change to Skip), `DELETE /votes/:id`, composite index migration `006_replace_votes_voter_index.rb` (`votes (voter_id, recorded_at, id)`), and Selenium Chrome UI specs organized under `spec/ui/{page_objects,pages,flows}/`.
  - Simple, composable O(N) least-compared pair selection in `PairwiseVoting::PairSelector` (surfacing newly added / least-compared items first with randomized left/right placement), `+1 / 0` preference scoring, `/rankings` → filtered `/votes` links, auto-submit `/votes` filter dropdown, and per-user `Bgg::RateLimiter` (`429` JSON + `Retry-After`) on `/bgg/search`.
- **Phase 4B — Game Groups & Flexible Group Rankings (Done)**:
  - Migration `007_create_groups.rb` (`groups`, `group_memberships`, `group_invitations`), `Groups::Repository`, `GroupInvitations::Repository`, and `Users::Repository#search_by_display_name` (database-agnostic `LOWER(display_name) LIKE ?`).
  - Pure Ruby composable weighted `Groups::Ranker` & `Groups::PreferenceSumRule` summing member scores across games compared by at least 1 group member while keeping `"Haven't played"` games visible with member context.
  - Pure RESTful routes & Tabletop Warm views (`Routes::Groups`, `Routes::GroupMemberships`, `Routes::GroupInvitations`, `Routes::UsersGroupInvitations`) with flat member permissions, display-name search invites, async `/users/me/group_invitations` inbox (with refresh hint), atomic acceptance via `POST /groups/:group_id/memberships`, contextual `DELETE` routes for cancel/decline, confirmed member removal/leave (deleting empty groups), and full endpoint + Selenium Chrome UI page & flow specs (`225` total specs, `0` failures).
- **Phase 4C — Security Hardening & Fly.io + Neon Deployment (Done)**:
  - Append-only `group_invitation_events` (`008_create_group_invitation_events.rb`, `GroupInvitations::EventsRepository`) recording `invited`/`accepted`/`declined`/`canceled` atomically and displayed on `/groups/:group_id/invitations`.
  - Edge Rack security middlewares mounted in `config.ru`: `Security::RequestBodyLimiter` (64 KB max, `413`) and bounded `Security::IpRateLimiter` (auth `10/60s`, writes & `/bgg/search` `60/60s`, global `120/60s`, `max_keys: 10_000`, `Fly-Client-IP` in production, exempting `/up` & static assets).
  - `Rack::Protection::AuthenticityToken` CSRF enforcement across all environments (ERB `<%= csrf_input %>` + `<meta name="csrf-token">` for JS forms), `secure: production?` session cookies, restrictive security headers & strict CSP, and input length limits (`display_name` 80, `email` 254, `password` 72 bytes, `group.name` 100).
  - Single-use signup invite codes (`009_create_signup_invite_codes.rb`, `SignupInviteCodes::Repository` storing SHA-256 digests, `REQUIRE_SIGNUP_INVITE=true` gate on `/users/new` & `POST /users`, `rake invites:generate[N]` & `rake invites:status`).
  - Fly.io + Neon Free Plan (`eu-central-1`) packaging: multi-stage non-root `ruby:3.4.13-slim` `Dockerfile`, `.dockerignore`, `config/puma.rb`, `fly.toml` (`fra`, `256mb`, concurrency limits, `/up` health check, `release_command = "bundle exec rake db:migrate"`), Sequel `:connection_validator` (`30s`), and [docs/setup-history.md](docs/setup-history.md). Live at `https://boardgames-voting.fly.dev/`.
- **Phase 4D — Post-Launch UX, Swiss Pairing, Fair Group Scoring, Group Structure & Page Objects Refactor (Done)**:
  - Catalog pagination (`GET /boardgames?page=N`, 50/page) and `Boardgames::Repository#find_by_ids` + `Votes::Repository#compared_boardgame_ids_for_voter` so voting, history, rankings, and groups scale cleanly beyond 50 boardgames.
  - Swiss-style similar-score partner pairing in `PairwiseVoting::PairSelector#select(scores: {})` wired from `Engine#next_matchup`.
  - Shared zero-JS `<details>` `?` help popover (`app/views/_voting_help.erb`) on `/votes/new`, `/votes`, and `/rankings`; 3-tier card separation on `/votes/new` (Vote / Mark unplayed / View on BGG ↗); plain-English copy & UTC timestamps on `/votes`; unified `"Unplayed games"` / `"Include again"` copy on `/rankings`; clearer release-year hint on `/boardgames/new`.
  - Migration `010_rename_group_invitation_events_to_group_events.rb` (`group_events` with `target_user_id`) logging `left` and `removed` membership events atomically alongside invitation events.
  - Ranking-wide `min_comparisons` normalized group scoring (`Groups::NormalizedPreferenceSumRule` + frozen `Groups::RankingContext`), dedicated `Routes::GroupRankings` (`GET /groups/:group_id/rankings`) subpage separate from `GET /groups/:id` details, and dedicated RESTful `GET /groups/:group_id/invitations/new` display-name search page.
  - Refactored all 16 `spec/ui/page_objects/*.rb` into living UI design documentation (`# Navigation`, `# Elements`, `# Actions`, `# Queries`, shared `BasePage` helpers); deployed live to `https://boardgames-voting.fly.dev/`.
- **Phase 4E — Game Ownership, Cached BGG Metadata & Group Game Recommender (Done)**:
  - Migration `011_create_users_owned.rb` (`users_owned`), `UsersOwned::Repository`, and `Routes::UsersOwned` (`POST /users/me/owned`, `DELETE /users/me/owned/:boardgame_id`), rendered on `/boardgames` as lightweight scroll-preserving `"Owned"` checkboxes + right-aligned `"Show only owned by me (N)"` filter (hidden when signed out; ownership is strictly a filter, never alters scores).
  - Migration `012_add_bgg_metadata_to_boardgames.rb` (`min_players`, `max_players`, `min_playtime`, `max_playtime`, `complexity`), `Bgg::Metadata`, `Bgg::Client#fetch_game` (`stats=1`) & batched `#fetch_games`, `rake bgg:backfill_metadata`, and calmer row layout with inline `BGG ↗` links + `.meta-chip` pills.
  - Pure Ruby `Boardgames::MetadataFilter`, shared `_metadata_filters.erb`, and `clean_filter_forms.js` (omitting blank/default query params) powering personal `/rankings` filters and the interactive Group Game Recommender (`Routes::GroupRecommender`, `GET /groups/:group_id/recommender`) with participant checkboxes (scoring strictly over selected participants) and `"Owned by participants only"` ON by default + warm reminder callout.
  - Full suite green (`283` total specs, `0` failures, `134` RuboCop files, `0` offenses, `0` audit vulnerabilities).
- **Next Up**:
  - Backfill local dev metadata (`bundle exec rake bgg:backfill_metadata`), deploy Phase 4E live to Fly.io (`fly deploy --ha=false`), and backfill production metadata (`fly ssh console -C "bundle exec rake bgg:backfill_metadata"`).
  - **Phase 5 (Future)**: Play-history log & fair rotation recommender, configurable user scoring weights (`comparisons_score`, `unplayed_count`, `more_votes_bonus`, `game_complexity`), and optional BGG category filters.
