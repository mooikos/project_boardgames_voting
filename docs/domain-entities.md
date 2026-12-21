# Domain Entities & Projections Registry

Living documentation of every domain entity, derived projection, and external integration resource in **Boardgames Voting**, along with its backing store and RESTful routes.

> **Maintenance rule**: Whenever adding, renaming, or reshaping a domain entity, projection, database table, or route group, update this file alongside the code.

## Core Persisted Entities

| Entity | Backing Table | Repository / Service | Routes | Access | Responsibility |
| --- | --- | --- | --- | --- | --- |
| **Boardgame** | `boardgames` | `Boardgames::Repository` | `GET /boardgames`, `GET /boardgames/new`, `POST /boardgames` | `GET /boardgames` public; `GET /boardgames/new` & `POST /boardgames` require login | Shared local boardgame catalog imported from BoardGameGeek (`bgg_id`, `name`, image URLs, plus cached `stats=1` gameplay metadata: `min_players`, `max_players`, `min_playtime`, `max_playtime`, `complexity`). Canonical BGG URLs are derived from `bgg_id`. |
| **Vote** | `votes` | `Votes::Repository` | `GET /votes`, `GET /votes/new`, `POST /votes`, `GET /votes/:id/edit`, `PATCH /votes/:id`, `DELETE /votes/:id` | Requires login | A single user's pairwise comparison outcome (`:left`, `:right`, or `:skip`) between two boardgames (`voter_id`, `left_id`, `right_id`, `outcome`, `recorded_at`). At most one comparison per pair per user; paginated and filterable by boardgame on `GET /votes`. |
| **User** | `users` | `Users::Repository`, `Auth::Authenticator` | `GET /users/new`, `POST /users`, `GET /users/me/edit`, `PATCH /users/me` | Sign up public; `/users/me/*` requires login | Registered voter account (`display_name`, normalized unique `email`, bcrypt `password_digest`). Supports case-insensitive display-name search for group invitations and self-service display-name editing. |
| **User Owned Boardgame** | `users_owned` | `UsersOwned::Repository` | `POST /users/me/owned`, `PATCH /users/me/owned/:boardgame_id`, `DELETE /users/me/owned/:boardgame_id` | Requires login | Per-user marker for boardgames the user physically owns (`user_id`, `boardgame_id`, optional `expanded_max_players`, `created_at`). Toggled via checkboxes (with an optional expansion max-players override) on `GET /boardgames` (hidden when signed out) and used strictly for filtering (`?owned_only=1` on catalog, owner expansion overrides on `/rankings`, and highest owner expansion among selected participants on the Game Recommender — never alters preference scores). |
| **User Unplayed Boardgame** | `users_unplayed` | `UsersUnplayed::Repository` | `GET /users/me/unplayed`, `POST /users/me/unplayed`, `DELETE /users/me/unplayed/:boardgame_id` | Requires login | Per-user marker for boardgames the user has not played (`user_id`, `boardgame_id`, `created_at`). Marking unplayed atomically removes that user's prior votes involving that game; `GET /users/me/unplayed` lists hidden games and deleting restores all pairs for that user & game. |
| **Group** | `groups` | `Groups::Repository` | `GET /groups`, `GET /groups/new`, `POST /groups`, `GET /groups/:id` (redirects to `/recommender`), `GET /groups/:id/edit` (Settings tab), `PATCH /groups/:id` | Requires login (`/groups/:id*` members only) | Named playgroup (`name`, timestamps) aggregating members' boardgame preferences across a 5-tab layout (**Recommender · Play history · Members · Invitations · Settings**). Any member can rename the group; automatically deleted when the last member leaves. |
| **Group Membership** | `group_memberships` | `Groups::Repository`, `GroupInvitations::Repository#accept` | `GET /groups/:group_id/members`, `POST /groups/:group_id/memberships`, `DELETE /groups/:group_id/memberships/:user_id` | Requires login (flat member permissions) | Links a `user` to a `group` (`group_id`, `user_id`, `joined_at`). `GET /members` lists current members and removal/leave controls; `POST` atomically accepts a pending invitation; `DELETE` removes a member or lets a member leave. |
| **Group Invitation** | `group_invitations` | `GroupInvitations::Repository` | `GET /groups/:group_id/invitations`, `GET /groups/:group_id/invitations/new`, `POST /groups/:group_id/invitations`, `DELETE /groups/:group_id/invitations/:id`, `GET /users/me/group_invitations`, `DELETE /users/me/group_invitations/:id` | Requires login (group members for `/groups/:group_id/...`, invitee for `/users/me/...`) | Relationship entity connecting a group and a non-member invitee (`group_id`, `inviter_id`, `invitee_id`, `created_at`). Exposed under both perspectives with dedicated `/invitations/new` display-name search and separate contextual `DELETE` routes for member cancel and invitee decline. |
| **Group Event** | `group_events` | `GroupInvitations::EventsRepository` | Displayed on `GET /groups/:group_id/invitations` | Requires login (group members only) | Append-only audit log of group invitation and membership actions (`invited`, `accepted`, `declined`, `canceled`, `left`, `removed`) storing `actor_id` and `target_user_id` atomically in the same transaction as each mutation. |
| **Group Play** | `group_plays`, `group_play_participants` | `GroupPlays::Repository` | `GET /groups/:group_id/plays`, `GET /groups/:group_id/plays/new`, `POST /groups/:group_id/plays`, `DELETE /groups/:group_id/plays/:id` | Requires login (group members only) | Logged group play session (`boardgame_id`, `played_on`, participating member IDs, optional `notes`, `recorded_by_user_id`). Recording a play atomically clears matching `users_unplayed` entries for the participating members and feeds recency rotation on the Game Recommender. |
| **Signup Invite Code** | `signup_invite_codes` | `SignupInviteCodes::Repository` | Consumed on `POST /users` when `REQUIRE_SIGNUP_INVITE=true`; minted via `rake invites:generate[N]` | Operator CLI / signup gate | Single-use registration gate storing only SHA-256 hex digests (`code_digest`, nullable `used_by_user_id`, `used_at`, `created_at`). Atomically claimed at most once per account. |

## Session Resource (Cookie-Backed)

| Resource | Backing Store | Service | Routes | Access | Responsibility |
| --- | --- | --- | --- | --- | --- |
| **Session** | Signed persistent 30-day `HttpOnly` cookie (`SameSite=Lax`) | `Auth::Authenticator`, `Routes::Sessions`, `Security::CsrfProtection` | `GET /sessions/new`, `POST /sessions`, `DELETE /sessions` | Public | Represents the currently signed-in browser session (`session[:user_id]`). Uses Sinatra `enable :method_override` for `DELETE` / `PATCH` forms; stale unauthenticated form submissions redirect cleanly to `/sessions/new` with a notice instead of raw `403`. |

## Derived Projections (Read-Only Aggregated Views)

| Projection | Derived From | Computed By | Routes | Access | Responsibility |
| --- | --- | --- | --- | --- | --- |
| **Rankings** | `boardgames` + current user's `votes` + `users_unplayed` | `PairwiseVoting::Engine#rankings`, `Boardgames::MetadataFilter` | `GET /rankings` | Requires login | Aggregated personal preference order showing each played boardgame's numeric score, comparison count, and cached BGG metadata, filterable by players, max duration, and complexity, with a header link to `/users/me/unplayed` when unplayed games exist. Read-only projection — no dedicated database table. |
| **Game Recommender** | `boardgames` + selected participants' `votes`, `users_unplayed`, `users_owned`, and `group_plays` | `Groups::Ranker` (`NormalizedPreferenceSumRule`, `VoteActivityBoostRule`, `UnplayedMembersRule`, `PlayRecencyRule`), `Groups::RecommenderGuideSandbox`, `Boardgames::MetadataFilter` | `GET /groups/:group_id/recommender`, `GET /groups/:group_id/recommender/guide` | Requires login (group members only) | Interactive, stateless group recommendation view. Scores strictly across the toggled-on participants (normalized to ranking-wide `min_comparisons`), exposes collapsible **Game filters** (housing `"Only games owned by selected participants"` ON by default + metadata filters) and **Scoring weights** (`preference_weight`, `vote_boost_weight`, `unplayed_weight`, `play_recency_weight`), shows `"Last played ..."` context & pre-filled `"Log play"` actions, and uses clean shareable query URLs. `/guide` provides a plain-English explanation, exact math reference, and an interactive in-memory 4-player / 6-game sandbox running directly on `Groups::Ranker`. |

## External Integration Proxies

| Resource | External Source | Service | Routes | Access | Responsibility |
| --- | --- | --- | --- | --- | --- |
| **BGG Search** | BoardGameGeek XML API2 (`/xmlapi2/search`) | `Bgg::Client`, `Bgg::Parser` | `GET /bgg/search` | Requires login (`401` JSON) | Server-side JSON proxy used by `/boardgames/new` so `BGG_API_TOKEN` never reaches the browser. Supports `exclude_expansions` (default `true`), optional `min_year`/`max_year` range filters, tags hits with `in_catalog`, and returns `502` on BGG failures. |

## Infrastructure / Entry Routes

| Route | Access | Purpose |
| --- | --- | --- |
| `GET /` | Public | Redirects signed-in users to `/votes/new`; renders the logged-out comparison showcase (`home.erb`) with mockup matchups and *How it works* for signed-out visitors. |
| `GET /privacy` | Public | GDPR Privacy Notice (`app/views/privacy.erb`) detailing data inventory, strictly necessary cookies, sub-processors, retention, 30-day DSR rights, and operator contact (`OPERATOR_*` ENV secrets). |
| `GET /legal` | Public | Legal Notice / Imprint (`app/views/legal.erb`) displaying provider details (`OPERATOR_*` ENV secrets), disclaimer, and BGG attributions. |
| `GET /up` | Public | Health check verifying database connectivity (`200 ok`). |

## Planned Future Entities & Projections

- **BGG Categories / Mechanics Filters** *(Future)*: Optional cached taxonomy tags for filtering personal rankings and group recommendations by theme or mechanism.
