# AGENTS.md — Working Notes & Session Handoff

## Working Agreements (MUST FOLLOW)

1. **Always confirm before file changes**: List the exact planned file creations/edits (1–3 small files per micro-step) and wait for the user's explicit go-ahead before creating or modifying files.
2. **Micro-step cadence with diff review**: Work in small, easy-to-follow steps (1–3 files at a time). After each step, run relevant tests, show the exact `git diff` (or new file summary) with a clear explanation, and make a focused git commit so the full history is easy to follow.
3. **Comment config/setup files clearly**: Add concise, generic comments above entries or categories in configuration/setup files explaining what each group is for.
4. **Drive iteratively with questions**: Keep proposing focused design questions (via multiple-choice where helpful) whenever a design choice arises.
5. **Keep documentation up to date**: After every round of decisions or completed phase, update `docs/project-decisions.md` (and `docs/setup-history.md` when setup/commands change) so work can always be resumed cleanly.
6. **Maintain the extractable playbook (`docs/playbook/`)**: Whenever we adopt a new reusable methodology habit, Ruby/tooling choice, or testing pattern, update `docs/playbook/methodology.md` and/or `docs/playbook/ruby-setup-guide.md`. Keep everything inside `docs/playbook/` strictly **project-agnostic** (zero boardgame or app-specific references) so the folder can be copied or extracted into other projects as-is.
7. **Keep Ruby code explicit and readable**: Prefer explicit `if / else / end` over ternary `? :` operators, avoid multi-value array returns, and raise custom domain errors on invalid actions instead of silently coercing or returning booleans.
8. **[TEMPORARY — remove this rule once `backup/` is empty and deleted] Prune `backup/` incrementally**: After each micro-step, delete any files in `backup/` whose replacement has now been cleanly re-implemented and committed.

## Architecture & Hard Boundaries

- **Reusable Pairwise Voting Module**: `lib/pairwise_voting/` (`PairwiseVoting`) is a plain, framework-agnostic Ruby library kept completely isolated inside `lib/pairwise_voting/` + `spec/pairwise_voting/` (no premature gem packaging — easy to extract into a gem when a second project exists).
  - **NEVER** leak Sinatra, PostgreSQL/Sequel, or boardgame domain concepts into `lib/pairwise_voting/`.
  - Keep `spec/pairwise_voting/` anonymized (generic `item_a`, `item_b`, `voter_1` IDs) and verify any repository implementations via a shared repository contract.
- **Web Stack**: Ruby `3.4.13` (via `asdf` / `.tool-versions`), modular Sinatra (`BoardgamesVoting::Web < Sinatra::Base`), Sequel + `pg` against local Docker PostgreSQL 19 (port `5432`, `BIGSERIAL` PKs), ERB + bespoke CSS + minimal vanilla JS (no Node/build pipeline).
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
- **Phase 1** (In Progress — Outside-In TDD):
  - Bootable Sinatra app (`config.ru`, `/`, `/vote`, `/rankings`) with uncompared-pair selection + completion state.
  - Pure Selenium WebDriver + lightweight Page Objects UI suite (`rake spec:ui`).
  - Static analysis & debugging (`rubocop` + performance/rake/rspec/sequel, `bundler-audit`, `debug`, Puma `8.1.4`, `rake quality:all`).
  - Extractable, project-agnostic playbook in `docs/playbook/`.
  - Simplified from premature local gem packaging to plain, framework-agnostic `lib/pairwise_voting/`.
- **Next Up**:
  - Extract inline voting/ranking logic from `app/web.rb` into `lib/pairwise_voting/` + anonymized specs.
  - **Phase 2**: Docker PostgreSQL 19, Sequel migrations, `SequelPairwiseRepository`, `bcrypt` auth, BGG entity importer.
  - **Phase 3**: Full web app — Skip, Haven't Played, Quick Undo, Personal Rankings, Comparison History, Catalog & BGG lookup, CSS/JS.
  - **Phase 4B**: Game ownership + Group game-night sessions with fair rotation recommender.
  - **Phase 4C**: Fly.io deployment (`Dockerfile`, `fly.toml`, production hardening).
