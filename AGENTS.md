# AGENTS.md — Working Notes & Session Handoff

## Working Agreements (MUST FOLLOW)

1. **Always confirm before file changes & explain the design idea**: Before proposing any new files or edits, explain the design rationale and class responsibilities, list the exact 1–3 small files, and wait for explicit go-ahead. Always use targeted edits (`edit_file`) on existing files rather than full-file overwrites so diffs stay crisp.
2. **Micro-step cadence with diff review**: Work in small, easy-to-follow steps (1–3 files at a time). After each step, run relevant tests, show the exact `git diff` (or new file summary) with a clear explanation, and make a focused git commit so the full history is easy to follow.
3. **Comment config/setup files clearly**: Add concise, generic comments above entries or categories in configuration/setup files explaining what each group is for.
4. **Drive iteratively with questions**: Keep proposing focused design questions (via multiple-choice where helpful) whenever a design choice arises.
5. **Always record technical decisions in `AGENTS.md` and docs**: Every time we agree on a technical detail, naming rule, testing convention, or architecture choice, update `AGENTS.md` and `docs/project-decisions.md` (plus `docs/setup-history.md` when setup/commands change) so work can always be resumed cleanly.
6. **Maintain the extractable playbook (`docs/playbook/`)**: Whenever we adopt a new reusable methodology habit, Ruby/tooling choice, or testing pattern, update the relevant topic file under `docs/playbook/methodology/` (strictly language-agnostic) or `docs/playbook/ruby/` (Ruby-specific). Keep everything inside `docs/playbook/` strictly **project-agnostic** and **rationale-focused** (explain *why* choices are made rather than hardcoding stale versions/magic values) so the folder can be copied or extracted into other projects as-is.
7. **Keep Ruby code explicit, modern, and readable**:
   - Use modern Ruby shorthand keyword/hash syntax (`matchup:`, `outcome:`, `compared_pairs:`) instead of `matchup: matchup`.
   - Prefer explicit `if / else / end` over ternary `? :` operators, avoid multi-value array returns, and avoid mutating passed-in hash/array arguments (return fresh data instead).
   - Use plain, everyday English names (e.g., `results`, `first_element_id`, `first_element_index`) rather than overly sophisticated or abbreviated identifiers.
   - Raise explicit custom domain errors (`UnknownOutcomeError`, `InvalidVoteError`, `DuplicateVoteError`, `InsufficientItemsError`) on invalid actions instead of silently coercing or returning booleans.
8. **Testing conventions**:
   - Prefer **sociable unit tests** inside the domain (use real fast in-memory collaborators like `PairSelector`; mock only external boundaries like HTTP APIs or clocks).
   - Keep **browser UI tests** black-box (assert visible browser behavior via Page Objects, never internal Ruby domain objects).
   - Match `subject` 1-to-1 with class names (`subject(:pair_selector)`), decouple endpoint/page tests by preparing initial state directly, and avoid chaining navigation with queries (`page.visit` then `page.entries`).
9. **[TEMPORARY — remove this rule once `backup/` is empty and deleted] Prune `backup/` incrementally**: After each micro-step, delete any files in `backup/` whose replacement has now been cleanly re-implemented and committed.

## Architecture & Hard Boundaries

- **Reusable Pairwise Voting Module**: `lib/pairwise_voting/` (`PairwiseVoting`) is a plain, framework-agnostic Ruby library kept completely isolated inside `lib/pairwise_voting/` + `spec/pairwise_voting/` (no premature gem packaging — easy to extract into a gem when a second project exists).
  - **NEVER** leak Sinatra, PostgreSQL/Sequel, or boardgame domain concepts into `lib/pairwise_voting/`.
  - **Responsibilities**:
    - `Matchup(left_id:, right_id:)` — pair shown to the voter.
    - `Vote(matchup:, outcome:)` — outcome recorded on a matchup (`:left` / `:right` today; designed to support future outcomes like unknown/unplayed games while still allowing at most 1 vote per pair).
    - `PairSelector` — outcome-agnostic pair tracking & O(N) combinatory selection (`initialize(item_ids:, compared_pairs:)`, `#mark_compared(first_id, second_id)`, `#select`).
    - `Engine` — single entry-point facade (`initialize(item_ids:, votes:)`, `#next_matchup`, `#vote(matchup:, outcome:)`, `#rankings`), raising `UnknownOutcomeError` on unrecognized outcomes.
  - Keep `spec/pairwise_voting/` anonymized (generic `item_a`, `item_b`, `voter_1` IDs).
- **Web Stack**: Project/app name is **Boardgames Voting**. Ruby `3.4.13` (via `asdf` / `.tool-versions`), modular Sinatra (`BoardgamesVoting::Web < Sinatra::Base`), Sequel + `pg` against local Docker PostgreSQL 19 (port `5432`, `BIGSERIAL` PKs), ERB + bespoke CSS + minimal vanilla JS (no Node/build pipeline).
  - **Database-agnostic schemas & queries**: Keep migrations and repository operations database-agnostic (standard Sequel types like `DateTime`, plain `#insert` over vendor-specific `ON CONFLICT` / `"timestamptz"`). Avoid speculative secondary indexes upfront, and always verify concrete query use cases are backed by appropriate indexes once implemented.
- **Domain Rules**:
  - Votes/comparisons are strictly per-user (`voter_id` = `users.id`).
  - **One pairwise comparison per pair** per user (`allow_repeat: false` default).
  - **UI copy**: Talk about **preferences**, **comparisons**, and numeric **score** — avoid "wins/losses" or "win rate" in user-facing views.
  - **BoardGameGeek (BGG)**: Used strictly as boardgame **identity & entity metadata** (`bgg_id`, title, year, player counts, playtime, images, description). Do **not** assume users have a BGG profile or BGG collection. Support `BGG_API_TOKEN` for live XML API2 calls plus local XML fixtures for offline dev/testing.
  - **Future Long-Term Goal**: Group game-night sessions recommending from games owned by attendees, balancing group preferences with play-history rotation so less-recently-played / unplayed games get rotated in.

## Environment & Commands

- Ruby is managed via `asdf` (`~/.asdf/shims/bundle`, Ruby `3.4.13`).
- Local archive of prior prototype lives in gitignored `backup/` (never committed).
- Commands:
  - Start Postgres: `docker compose up -d --wait` (once wired in Phase 2)
  - Prepare & seed DBs: `bundle exec rake db:prepare db:seed` (once wired in Phase 2)
  - Run fast test suite: `bundle exec rake`
  - Run Selenium Chrome UI suite: `bundle exec rake spec:ui` (`HEADLESS=0` to watch live)
  - Run full test suite: `bundle exec rake spec:all`
  - Run quality checks: `bundle exec rake quality:all` (`quality:lint` for RuboCop, `quality:audit` for `bundler-audit`)
  - Run local web server: `bundle exec puma -p 9292`

## Current Progress

- **Phase 0** (Done): Clean git reset (`backup/` archived & gitignored), fresh blueprint (`AGENTS.md`, `docs/project-decisions.md`).
- **Phase 1** (Done — Outside-In TDD):
  - Bootable Sinatra app (**Boardgames Voting**: `config.ru`, `/`, `/vote`, `/rankings`) delegating all voting, pair selection, and ranking logic to `lib/pairwise_voting/`.
  - `PairwiseVoting` (`Matchup`, `Vote`, `Rating`, `PairSelector`, `Engine`) with combinatory O(N) uncompared-pair selection, flexible `Vote(matchup:, outcome:)`, custom errors, and anonymized specs.
  - Pure Selenium WebDriver + lightweight Page Objects UI suite (`rake spec:ui`).
  - Static analysis & debugging (`rubocop` + performance/rake/rspec/sequel, `bundler-audit`, `debug`, Puma `8.1.4`, `rake quality:all`).
  - Extractable, project-agnostic playbook in `docs/playbook/`.
- **Next Up**:
  - **Phase 2**: Docker PostgreSQL 19, Sequel migrations, persistence repository, `bcrypt` auth, BGG entity importer.
  - **Phase 3**: Full web app — Skip, Haven't Played, Quick Undo, Personal Rankings, Comparison History, Catalog & BGG lookup, CSS/JS.
  - **Phase 4B**: Game ownership + Group game-night sessions with fair rotation recommender.
  - **Phase 4C**: Fly.io deployment (`Dockerfile`, `fly.toml`, production hardening).
