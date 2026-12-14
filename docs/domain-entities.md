# Domain Entities & Projections Registry

Living documentation of every domain entity, derived projection, and external integration resource in **Boardgames Voting**, along with its backing store and RESTful routes.

> **Maintenance rule**: Whenever adding, renaming, or reshaping a domain entity, projection, database table, or route group, update this file alongside the code.

## Core Persisted Entities

| Entity | Backing Table | Repository / Service | Routes | Access | Responsibility |
| --- | --- | --- | --- | --- | --- |
| **Boardgame** | `boardgames` | `Boardgames::Repository` | `GET /boardgames`, `GET /boardgames/new`, `POST /boardgames` | `GET /boardgames` public; `GET /boardgames/new` & `POST /boardgames` require login | Shared local boardgame catalog seeded/imported from BoardGameGeek (`bgg_id`, `name`, image URLs). Canonical BGG URLs are derived from `bgg_id`. |
| **Vote** | `votes` | `Votes::Repository` | `GET /votes`, `GET /votes/new`, `POST /votes`, `GET /votes/:id/edit`, `PATCH /votes/:id`, `DELETE /votes/:id` | Requires login | A single user's pairwise comparison outcome (`:left`, `:right`, or `:skip`) between two boardgames (`voter_id`, `left_id`, `right_id`, `outcome`, `recorded_at`). At most one comparison per pair per user; paginated and filterable by boardgame on `GET /votes`. |
| **User** | `users` | `Users::Repository`, `Auth::Authenticator` | `GET /users/new`, `POST /users` | Public | Registered voter account (`display_name`, normalized unique `email`, bcrypt `password_digest`). |
| **User Unplayed Boardgame** | `users_unplayed` | `UsersUnplayed::Repository` | `POST /users/me/unplayed`, `DELETE /users/me/unplayed/:boardgame_id` | Requires login | Per-user marker for boardgames the user has not played (`user_id`, `boardgame_id`, `created_at`). Marking unplayed atomically removes that user's prior votes involving that game; deleting restores all pairs for that user & game. |

## Session Resource (Cookie-Backed)

| Resource | Backing Store | Service | Routes | Access | Responsibility |
| --- | --- | --- | --- | --- | --- |
| **Session** | Signed `HttpOnly` cookie (`SameSite=Lax`) | `Auth::Authenticator`, `Routes::Sessions` | `GET /sessions/new`, `POST /sessions`, `DELETE /sessions` | Public | Represents the currently signed-in browser session (`session[:user_id]`). Uses Sinatra `enable :method_override` for `DELETE /sessions` from HTML forms. |

## Derived Projections (Read-Only Aggregated Views)

| Projection | Derived From | Computed By | Routes | Access | Responsibility |
| --- | --- | --- | --- | --- | --- |
| **Rankings** | `boardgames` + current user's `votes` + `users_unplayed` | `PairwiseVoting::Engine#rankings` | `GET /rankings` | Requires login | Aggregated personal preference order showing each played boardgame's numeric score and comparison count, plus a separate `"Haven't played"` section with `"Now played"` restore actions. Read-only projection — no dedicated database table. |

## External Integration Proxies

| Resource | External Source | Service | Routes | Access | Responsibility |
| --- | --- | --- | --- | --- | --- |
| **BGG Search** | BoardGameGeek XML API2 (`/xmlapi2/search`) | `Bgg::Client`, `Bgg::Parser` | `GET /bgg/search` | Requires login (`401` JSON) | Server-side JSON proxy used by `/boardgames/new` so `BGG_API_TOKEN` never reaches the browser. Supports `exclude_expansions` (default `true`), optional `min_year`/`max_year` range filters, tags hits with `in_catalog`, and returns `502` on BGG failures. |

## Infrastructure / Entry Routes

| Route | Access | Purpose |
| --- | --- | --- |
| `GET /` | Public | Entry redirect to `/boardgames`. |
| `GET /up` | Public | Health check verifying database connectivity (`200 ok`). |

## Planned Future Entities & Projections

- **Group Rankings** *(Phase 4B)*: Derived read-only projection aggregating individual rankings across a selected group of users.
- **Game Ownership** *(Phase 4B)*: Links `users` to the `boardgames` they physically own.
- **Game Night** *(Phase 4B)*: Group session entity combining attendee lists, owned games, play history, and fair-rotation recommendations.
