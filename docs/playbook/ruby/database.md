# Database & Persistence

Rationale behind database tooling, schema design, migrations, and test isolation in Ruby projects.

## 1. Library Choice: Sequel + Thin Repositories

- **Sequel** provides a lightweight, composable lazy SQL query builder (`db[:table]`) and clean reversible migrations without tying domain entities to ActiveRecord inheritance or callbacks.
- **Thin repository classes** isolate SQL queries in one place and hydrate rows into immutable Ruby `Data.define` domain objects, keeping web routes and domain logic decoupled from persistence details.

## 2. Database-Agnostic Schemas & Operations

- **Prefer portable Sequel column types and expressions** (`DateTime`, `String`, `Integer`, `Bignum`, standard foreign keys, Sequel's portable `check` DSL) rather than vendor-specific column names or raw SQL (such as PostgreSQL-only `"timestamptz"`).
- **Store timestamps in UTC** globally (`Sequel.default_timezone = :utc`) so time comparisons remain consistent across environments and databases.
- **Prefer simple standard operations** (plain `#insert` + `#find`) over vendor-specific upsert clauses (`ON CONFLICT`) unless a concrete concurrency or bulk-sync requirement genuinely calls for it.
- **Bound list queries by default**: Repository listing methods (such as `#all(limit: DEFAULT_LIMIT, offset: 0)`) should apply a sensible default limit and pagination offset rather than performing unbounded full-table reads.

## 3. YAGNI Schema & Query-Driven Indexing

- **Start with the minimum columns actually needed** for current features; add future filter/metadata columns via small, focused migrations once those features are built.
- **Avoid speculative secondary indexes upfront**: keep identity uniqueness (`unique: true`) and integrity constraints (`check`, foreign keys) in place, and only add targeted indexes once concrete production query patterns exist (never add production ordering or indexes solely to satisfy a test or hypothetical future feature).
- **Maintain a living index registry (`docs/database-indexes.md`)**: Document every table's indexes and the exact repository query each serves, updating it whenever queries or migrations change so unused or missing indexes are caught early.

## 4. Local Setup, Configuration & Lifecycle Tasks

- **Docker Compose** provides an isolated, reproducible local database container with a named data volume and readiness `healthcheck` so startup commands (`docker compose up -d --wait`) wait until the database accepts connections.
- **Single `Database` configuration module (`config/database.rb`)**:
  - Prefers `ENV["DATABASE_URL"]` (and `ENV["TEST_DATABASE_URL"]` in test) when present, falling back to local Docker defaults.
  - Exposes a lazy, thread-safe memoized pool (`Database.connection` guarded by a `Mutex`, with `Database.disconnect!` for clean reset) and an explicit bounded `max_connections` pool size aligned with the web server's thread count — ensuring multi-threaded servers like Puma share one Sequel connection pool per process instead of opening a new pool per request.
  - Exposes focused lifecycle methods (`connect`, `create!`, `drop!`, `migrate!`, `migrate_env!`) — with `drop!` explicitly guarding against non-local environments (`development`/`test` only).
- **Consistent `namespace :db` Rake tasks**: `db:create`, `db:drop`, `db:migrate`, `db:prepare`, and `db:reset`.

## 5. Uniform Test Database Cleanup

- Clean test tables uniformly in a global RSpec `after` hook rather than relying on manual `:db` tags or single-thread transaction rollbacks:
  - **Zero forgotten tags**: every spec starts from a clean slate automatically.
  - **Multi-thread safe**: browser UI tests (where the embedded web server runs in a separate thread using its own database connection) see committed test setup rows cleanly without transaction-isolation surprises or special-case branches.
