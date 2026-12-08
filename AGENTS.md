# AGENTS.md — Working Notes & Session Handoff

## Working Agreements (MUST FOLLOW)

1. **Always confirm before file changes**: List the exact planned file creations/edits (1–3 small files per micro-step) and wait for the user's explicit go-ahead before creating or modifying files.
2. **Micro-step cadence with diff review**: Work in small, easy-to-follow steps (1–3 files at a time). After each step, run relevant tests, show the exact `git diff` (or new file summary) with a clear explanation, and make a focused git commit so the full history is easy to follow.
3. **Comment config/setup files clearly**: Add concise, generic comments above entries or categories in configuration/setup files explaining what each group is for.
4. **Drive iteratively with questions**: Keep proposing focused design questions (via multiple-choice where helpful) whenever a design choice arises.
5. **Keep documentation up to date**: After every round of decisions or completed phase, update `docs/project-decisions.md` (and `docs/setup-history.md` when setup/commands change) so work can always be resumed cleanly.
6. **Maintain the extractable playbook (`docs/playbook/`)**: Whenever we adopt a new reusable methodology habit, Ruby/tooling choice, or testing pattern, update `docs/playbook/methodology.md` and/or `docs/playbook/ruby-setup-guide.md`. Keep everything inside `docs/playbook/` strictly **project-agnostic** (zero boardgame or app-specific references) so the folder can be copied or extracted into other projects as-is.

## Architecture & Hard Boundaries

- **Extracted Reusable Gem**: `gems/pairwise_voting/` (`PairwiseVoting`) is a zero-dependency Ruby library (`>= 3.2`) loaded via `path:` in the root `Gemfile`.
  - **NEVER** leak Sinatra, PostgreSQL/Sequel, or boardgame domain concepts into `gems/pairwise_voting/`.
  - Keep the repository storage contract verified by `gems/pairwise_voting/spec/support/repository_contract.rb` (shared by both `InMemory` and `SequelPairwiseRepository`).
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
- Commands (once wired in Phases 1–2):
  - Start Postgres: `docker compose up -d --wait`
  - Prepare & seed DBs: `bundle exec rake db:prepare db:seed`
  - Run full test suite (gem + app): `bundle exec rake`
  - Run local web server: `bundle exec puma -p 9292`

## Current Progress

- **Phase 0** (Done): Clean git reset (`backup/` archived & gitignored), fresh blueprint (`AGENTS.md`, `docs/project-decisions.md`).
- **Next Up**:
  - **Phase 1**: Project scaffold & `gems/pairwise_voting/` local gem (micro-steps 1.1–1.7).
  - **Phase 2**: Docker PostgreSQL 19, Sequel migrations, `SequelPairwiseRepository`, `bcrypt` auth, BGG entity importer (micro-steps 2.1–2.6).
  - **Phase 3**: Sinatra web app — Compare, Quick Undo, Personal Rankings, Comparison History, Catalog & BGG lookup (micro-steps 3.1–3.7).
  - **Phase 4B**: Game ownership + Group game-night sessions with fair rotation recommender.
  - **Phase 4C**: Fly.io deployment (`Dockerfile`, `fly.toml`, production hardening).
