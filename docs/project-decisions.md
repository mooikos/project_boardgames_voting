# Project Decisions & Living Specification

Last updated: 2026-11-30

## 1. Vision & Product Goals

- Build an iterative **Boardgames Voting** web app in **Ruby + Sinatra** where users compare two boardgames at a time (choosing left or right) to express personal preferences.
- **Reusable Pairwise Voting Engine**: Keep the "voting between two things" logic in completely separate, framework-agnostic Ruby classes (`lib/pairwise_voting/`) with zero Sinatra, Sequel, or boardgame coupling — applying YAGNI by avoiding premature gem packaging while keeping extraction into a gem trivial once a second project needs it.
- **Long-Term Goal**: Given a group of people joining a game-night session, recommend boardgames owned by attendees — not always picking the single highest-rated game, but **rotating across owned games** so multiple games get played and none are ignored.

## 2. Recorded Decisions

### Working Process
- Build in **micro-steps (1–3 small files at a time)** so every single change is easy to follow.
- **File-change confirmation**: Always list planned file creations/edits and wait for explicit approval before modifying files.
- **Diff & commit cadence**: Show the exact diff and explain each change after every micro-step, verify tests, and make a small, focused git commit.
- **Commented configuration**: Keep config/setup files cleanly commented with concise, generic category headers.
- Maintain living documentation (`AGENTS.md`, `docs/project-decisions.md`, `docs/setup-history.md`) so work can always be resumed cleanly.

### Stack & Infrastructure
- **Ruby**: `3.4.13` via `asdf` (`.tool-versions`).
- **Web Framework**: Modular Sinatra (`sinatra` 4 + `puma`, server-rendered ERB, bespoke CSS & vanilla JS, zero Node build pipeline).
- **Database**: Local PostgreSQL 19 via Docker Compose (`postgres:19`, port `5432`), accessed via **Sequel** (`sequel` + `pg`).
- **Primary Keys**: Standard PostgreSQL `BIGSERIAL` (`bigint`) primary keys with foreign keys.
- **Deployment Target**: Fly.io (planned in Phase 4C, using `ENV["DATABASE_URL"]` and `GET /up` health check).
- **Testing**: RSpec (`spec:fast` via `rack-test` + unit specs, `spec:ui` via pure Selenium WebDriver + Chrome + lightweight Page Objects, `spec:all` for everything).
- **Static Analysis & Debugging**: `rubocop` (+ `rubocop-rspec`, `rubocop-performance`, `rubocop-rake`, `rubocop-sequel`), `bundler-audit` (`rake quality:all`), and Ruby's `debug` gem. *(Skip `brakeman` since it is Rails-specific and does not apply to Sinatra; rely on RuboCop `Security/*` cops, `bundler-audit`, and Sinatra's `Rack::Protection`.)*

### Reusable `PairwiseVoting` Module (`lib/pairwise_voting/`)
- Kept as a clean, framework-agnostic plain Ruby module inside `lib/pairwise_voting/` + anonymized `spec/pairwise_voting/` (YAGNI: no `.gemspec` or separate local gem runner until a second project actually needs it).
- **Future Selection Enhancement**: Move beyond purely random uncompared pairs to prioritize items the voter has **not yet voted on / compared** (least-compared items first) so every game gets ranked quickly.
- Per-voter isolation: all votes, skips, ratings, and item exclusions are scoped by `voter_id`.
- Actions supported:
  - Choose left or right (`swipe(voter_id:, matchup:, direction: :left | :right)` or `record_vote`).
  - Skip a pair without affecting scores (`skip_matchup`).
  - Exclude / unexclude an item for a voter (`exclude_item` / `unexclude_item`, e.g., "haven't played").
  - Inspect & edit past votes (`votes_for`, `last_vote`, `undo_last_vote`, `flip_vote`, `remove_vote`) using persisted `Vote#id` and repository CRUD (`find_vote`, `update_vote`, `delete_vote`), automatically recalculating ratings via `recalculate_ratings(voter_id:)`.
- **One comparison per pair**: `Selectors::Random` defaults to `allow_repeat: false` so each unordered pair `(A, B)` is compared at most once per voter. Skipped unvoted pairs may be revisited once fresh pairs run out; returns `nil` when all pairs have been compared. (`allow_repeat: true` remains available for other projects.)
- Pluggable **Scorer** (default `Scorers::Elo`, hidden from end-user UI copy) and pluggable **Selector** (default `Selectors::Random`).

### Boardgames Domain & BGG Integration
- **BGG is used strictly for game identity & entity data** (`bgg_id`, name, year published, player counts, playing time, image/thumbnail URLs, description).
- **Do NOT expect users to have a BoardGameGeek profile or collection.**
- Live BGG XML API2 (`/xmlapi2/search`, `/xmlapi2/thing`) supports `BGG_API_TOKEN` Bearer auth + HTTP 202 retry, paired with local XML fixture import (`db/seeds/bgg_sample_catalog.xml`) so dev and tests work offline.
- Shared catalog first; game ownership will be introduced cleanly in Phase 4B alongside group game-night sessions.

### Auth & UI/UX
- **Email + Password auth** (`bcrypt`, normalized unique emails, `HttpOnly` signed session cookie).
- **Comparison UX**: Side-by-side cards with click buttons + keyboard shortcuts (`←` / `→` to prefer, `↓` / `s` to skip, `z` to undo last preference), plus `"Haven't played"` per card.
- **Undo & History UX**: Quick Undo bar on `/vote` undoes preference comparisons only (recalculating rankings and immediately re-showing that exact pair). Dedicated `/history` page in the top nav lists comparisons newest-first with a game filter, **Flip** (`A ↔ B`), and **Remove** actions that recalculate rankings automatically.
- **Copy & Rankings**: Use preference/comparison language ("Which would you rather play?", "Preferred A over B", "N comparison(s)") and display the numeric score on `/rankings`, while avoiding "wins/losses" and "win rate". Rankings page shows ranked preferences, uncompared games, and an Excluded / Haven't Played section with one-click Restore.

## 3. Micro-Step Rebuild Roadmap

- [x] **Phase 0**: Clean git reset (archived prior files to gitignored `backup/`), fresh blueprint (`AGENTS.md`, `docs/project-decisions.md`).
- [ ] **Phase 1**: Project scaffold & `gems/pairwise_voting/` local gem (Steps 1.1–1.7).
- [ ] **Phase 2**: Docker PostgreSQL 19, Sequel migrations, `SequelPairwiseRepository`, `bcrypt` auth, BGG entity parser/client/importer + sample XML seed (Steps 2.1–2.6).
- [ ] **Phase 3**: Sinatra web app — Compare, Quick Undo, Personal Rankings, Comparison History, Catalog & BGG lookup (Steps 3.1–3.7).
- [ ] **Phase 4B**: Game ownership (users mark which catalog games they own) + Group game-night sessions with a group play log and fair rotation recommender (ranked shortlist + reasons like "Loved by group" / "Not played in a while").
- [ ] **Phase 4C**: Fly.io deployment (`Dockerfile`, `fly.toml`, production env/session hardening, release migration command).
