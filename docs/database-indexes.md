# Database Indexes Registry

Living documentation of every index in **Boardgames Voting** and the concrete query it serves.

> **Maintenance rule**: Whenever adding a new database query, changing an existing query pattern, or adding/removing a migration index, review and update this file alongside the migration. Follow YAGNI — only index concrete queries that exist today, never speculative future queries or test-only ordering.

## `users`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `001_create_users.rb` | `Users::Repository#find(id)` (`WHERE id = ?`) on every authenticated request via `current_user` |
| Unique constraint | `email` | `001_create_users.rb` | Enforces unique normalized emails on signup and backs `Users::Repository#find_credentials_by_email(email)` (`WHERE email = ?`) on login |

> Note: `Users::Repository#search_by_display_name` uses a bounded case-insensitive substring `LIKE` (`LIMIT 20`). Intentionally unindexed per YAGNI while the user table is small.

## `boardgames`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `002_create_boardgames.rb` | `Boardgames::Repository#find(id)` (`WHERE id = ?`) and foreign-key lookups from `votes` |
| Unique constraint | `bgg_id` | `002_create_boardgames.rb` | Prevents duplicate BGG imports; backs `#find_by_bgg_id(bgg_id)` (`WHERE bgg_id = ?`) and `#filter_existing_bgg_ids(ids)` (`WHERE bgg_id IN (...)`) |
| Secondary index | `name` | `004_add_query_indexes.rb` | Backs paginated alphabetical catalog listing in `Boardgames::Repository#all(limit:, offset:)` (`ORDER BY name LIMIT ? OFFSET ?`) |

## `votes`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `003_create_votes.rb` | Row identity and single-row edits/deletes (`GET /votes/:id/edit`, `PATCH /votes/:id`, `DELETE /votes/:id`) |
| Composite index | `(voter_id, recorded_at, id)` | `006_replace_votes_voter_index.rb` | Replaces single-column `voter_id`; backs newest-first paginated `/votes` (`WHERE voter_id = ? ORDER BY recorded_at DESC, id DESC LIMIT ? OFFSET ?`) via reverse B-tree scan, and leftmost `voter_id` still serves `Votes::Repository#for_voter(voter_id)` and `#delete_for_voter_and_boardgame` |

## `users_unplayed`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `005_create_users_unplayed.rb` | Row identity |
| Unique constraint | `(user_id, boardgame_id)` | `005_create_users_unplayed.rb` | Prevents duplicate unplayed markers per user & game; leftmost prefix (`user_id`) also backs per-user unplayed lookups (`WHERE user_id = ?`) and single-pair deletes (`WHERE user_id = ? AND boardgame_id = ?`) |

## `users_owned`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `011_create_users_owned.rb` | Row identity |
| Unique constraint | `(user_id, boardgame_id)` | `011_create_users_owned.rb` | Prevents duplicate ownership markers per user & game; leftmost prefix (`user_id`) backs per-user (`WHERE user_id = ?`), multi-participant (`WHERE user_id IN (...)`), and single-pair delete lookups |

## `groups`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `007_create_groups.rb` | Row identity and `GET /groups/:id` lookups (`WHERE id = ?`) |

## `group_memberships`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `007_create_groups.rb` | Row identity |
| Unique constraint | `(group_id, user_id)` | `007_create_groups.rb` | Prevents duplicate memberships; leftmost `group_id` backs listing members of a group (`WHERE group_id = ?`) and membership checks (`WHERE group_id = ? AND user_id = ?`) |
| Secondary index | `user_id` | `007_create_groups.rb` | Backs listing all groups the signed-in user belongs to (`WHERE user_id = ?`) on `GET /groups` |

## `group_invitations`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `007_create_groups.rb` | Row identity and single-invite cancel/decline deletes |
| Unique constraint | `(group_id, invitee_id)` | `007_create_groups.rb` | Prevents duplicate pending invitations; leftmost `group_id` backs listing outgoing invitations on `GET /groups/:group_id/invitations` and accepting an invite on `POST /groups/:group_id/memberships` |
| Secondary index | `invitee_id` | `007_create_groups.rb` | Backs the signed-in user's incoming invitations inbox (`WHERE invitee_id = ?`) on `GET /users/me/group_invitations` |

## `group_events`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `008_create_group_invitation_events.rb` (renamed in `010_rename_group_invitation_events_to_group_events.rb`) | Row identity |
| Composite index | `(group_id, occurred_at, id)` | `008_create_group_invitation_events.rb` (renamed in `010_rename_group_invitation_events_to_group_events.rb`) | Backs newest-first bounded group activity history (invitations and membership changes) per group (`WHERE group_id = ? ORDER BY occurred_at DESC, id DESC LIMIT ?`) |

## `group_plays`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `013_create_group_plays.rb` | Row identity and scoped deletion (`DELETE /groups/:group_id/plays/:id`) |
| Composite index | `(group_id, played_on, id)` | `013_create_group_plays.rb` | Backs newest-first paginated play logs (`WHERE group_id = ? ORDER BY played_on DESC, id DESC LIMIT ? OFFSET ?`) and per-group recency lookups (`MAX(played_on)` per `boardgame_id`) |

## `group_play_participants`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `013_create_group_plays.rb` | Row identity |
| Unique constraint | `(group_play_id, user_id)` | `013_create_group_plays.rb` | Prevents duplicate participant entries per logged play and backs joining participants for paginated play logs (`WHERE group_play_id IN (...)`) and recency lookups |

## `signup_invite_codes`

| Index / Constraint | Columns | Source Migration | Query / Purpose |
| --- | --- | --- | --- |
| Primary key | `id` | `009_create_signup_invite_codes.rb` | Row identity |
| Unique constraint | `code_digest` | `009_create_signup_invite_codes.rb` | Enforces unique SHA-256 invite code digests and backs atomic single-use lookup & claim (`WHERE code_digest = ? AND used_by_user_id IS NULL`) on `POST /users` |
