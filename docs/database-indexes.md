# Database Indexes Registry

Living documentation of every index in **Boardgames Voting** and the concrete query it serves.

> **Maintenance rule**: Whenever adding a new database query, changing an existing query pattern, or adding/removing a migration index, review and update this file alongside the migration. Follow YAGNI — only index concrete queries that exist today, never speculative future queries or test-only ordering.

## `users`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `001_create_users.rb` | `Users::Repository#find(id)` (`WHERE id = ?`) on every authenticated request via `current_user` |
| Unique constraint | `email` | `001_create_users.rb` | Enforces unique normalized emails on signup and backs `Users::Repository#find_credentials_by_email(email)` (`WHERE email = ?`) on login |

## `boardgames`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `002_create_boardgames.rb` | `Boardgames::Repository#find(id)` (`WHERE id = ?`) and foreign-key lookups from `votes` |
| Unique constraint | `bgg_id` | `002_create_boardgames.rb` | Prevents duplicate BGG imports; backs `#find_by_bgg_id(bgg_id)` (`WHERE bgg_id = ?`) and `#filter_existing_bgg_ids(ids)` (`WHERE bgg_id IN (...)`) |
| Secondary index | `name` | `004_add_query_indexes.rb` | Backs paginated alphabetical catalog listing in `Boardgames::Repository#all(limit:, offset:)` (`ORDER BY name LIMIT ? OFFSET ?`) |

## `votes`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `003_create_votes.rb` | Row identity (and future single-row updates/deletes in `/votes` comparison history) |
| Secondary index | `voter_id` | `004_add_query_indexes.rb` | Backs `Votes::Repository#for_voter(voter_id)` (`WHERE voter_id = ?`) on every `/votes/new` and `/rankings` request without scanning other users' votes |

## `users_unplayed`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `005_create_users_unplayed.rb` | Row identity |
| Unique constraint | `(user_id, boardgame_id)` | `005_create_users_unplayed.rb` | Prevents duplicate unplayed markers per user & game; leftmost prefix (`user_id`) also backs per-user unplayed lookups (`WHERE user_id = ?`) and single-pair deletes (`WHERE user_id = ? AND boardgame_id = ?`) |

## Intentionally Deferred Indexes (YAGNI)

- **`votes (voter_id, recorded_at)`**: Deferred until Phase 3 adds newest-first **Comparison History** (`GET /votes`), at which point we will revisit whether a timestamped index is warranted for the actual queries implemented.
