# Scoring & Recommendations Reference

How **Boardgames Voting** turns individual pairwise comparisons into personal rankings and fair, customizable group game recommendations.

> **Maintenance rule**: Whenever recommender scoring rules, weights, defaults, or formulas change, update `app/views/groups/recommender/guide.erb`, `app/views/groups/recommender/_help.erb`, `lib/boardgames_voting/groups/recommender_guide_sandbox.rb`, and this document together so players always see accurate explanations and sandbox results.

---

## 1. Personal Pairwise Scoring (`PairwiseVoting`)

Every voter compares boardgames head-to-head at most once per pair (`allow_repeat: false`):

- **Prefer Left / Prefer Right (`:left` / `:right`)**: adds **`+1`** to the chosen game and **`0`** to the other game, incrementing both games' `comparisons` count by `1`.
- **Skip (`:skip`)**: marks the pair as already compared so it is not asked again, adding **`0`** to both games and **`0`** to their `comparisons` counts.
- **Unplayed (`users_unplayed`)**: hides a game from that user's future matchups and personal rankings, and atomically deletes that user's past comparisons involving that game. Restoring the game via **Include again** on `/rankings` makes its pairs available for voting again.
- **Personal ranking order** (`/rankings`):
  1. Only games with `comparisons > 0` are shown.
  2. Ordered by `score DESC`, then `comparisons DESC`, then game name `ASC`.

### Pair Selection (Middle-Out Swiss Pairing with Placement Cap)

`PairwiseVoting::PairSelector#select(scores: {}, placement_threshold: 5)` chooses the next matchup in `O(N)` time using each game's smoothed preference rate `(score + 0.5) / (comparisons + 1.0)`:

1. **First game**: while any active (non-excluded) game has fewer than **`5` comparisons**, pick the least-compared game so newly added games are placed quickly; once every eligible game has reached `5` comparisons, sample freely across eligible games so one new game does not monopolize matchups.
2. **Partner**: among its uncompared active partners, pick the one with the **closest preference rate** (breaking ties by fewest comparisons). Because a brand-new `0/0` game starts at **`0.50`** (middle of your rankings) instead of `0`, it jumps immediately toward top or bottom tiers in 3–4 votes rather than grinding from the bottom up.
3. **Display order**: randomize left vs. right placement so position bias does not skew votes.

---

## 2. Group Game Recommender (`Groups::Ranker`)

The Group Game Recommender (`GET /groups/:group_id/recommender`) combines personal ratings across **only the selected participants** (group members toggled off are excluded from scoring, `min_comparisons`, unplayed counts, and ownership filtering).

Games with zero comparisons across all selected participants are omitted. Games marked **unplayed** by some (but not all) participants remain visible with participant comparison & unplayed context.

### Rule 1: `NormalizedPreferenceSumRule` (default weight: `1.0`, range `0.0..2.0`)

To prevent someone with 100 comparisons from drowning out someone with 5 comparisons, the ranker computes a single **ranking-wide `min_comparisons`** baseline once per request:

```text
min_comparisons = min(comparisons for every (participant, game) entry where comparisons > 0)
```

For each game `G`, each selected participant contributes:

```text
if participant compared G (comparisons > 0):
  contribution = (score / comparisons) * min_comparisons
else:
  contribution = 0
```

**Why ranking-wide `min_comparisons` instead of per-game `min_comparisons`?**
Because `min_comparisons` stays constant across every game in the ranking, adding a lighter voter's preference to a game can **never** shrink that game's score relative to another game they didn't compare.

**Worked example (`min_comparisons = 2`):**
- Alice: `8/9` → `(8 / 9) * 2 = 1.78`
- Bob: `3/6` → `(3 / 6) * 2 = 1.00`
- Charlie: `2/2` → `(2 / 2) * 2 = 2.00`
- Game compared by all 3 → `1.78 + 1.00 + 2.00 = 4.78`
- Game compared only by Alice & Bob → `1.78 + 1.00 = 2.78`

### Rule 2: `VoteActivityBoostRule` (default weight: `0.0`, range `0.0..2.0`)

Rewards participants who have made more non-skip comparisons overall so groups can incentivize active voting without letting heavy voters overwhelm newcomers:

```text
if participant compared G (comparisons > 0):
  boost_contribution = vote_boost_weight * normalized_member_score * log10(1 + member_total_comparisons)
else:
  boost_contribution = 0
```

Combined with `NormalizedPreferenceSumRule` (default `1.0`), each participant's effective preference multiplier starts at **`1.0×`** and grows smoothly by order of magnitude:
- **`vote_boost_weight = 0.0` (default)**: `1.0×` for everyone (strict equal weight).
- **`vote_boost_weight = 0.5`**: `1` comparison → `1.15×`, `9` comparisons → `1.50×`, `99` comparisons → `2.00×`.
- **`vote_boost_weight = 1.0`**: `1` comparison → `1.30×`, `9` comparisons → `2.00×`, `99` comparisons → `3.00×`.

### Rule 3: `UnplayedMembersRule` (default weight: `0.0`, range `-2.0..+2.0`)

Adjusts a game's score based on how many selected participants marked it unplayed, scaled by the same `min_comparisons` baseline so it remains proportional to `NormalizedPreferenceSumRule` regardless of voting volume:

```text
unplayed_contribution = unplayed_weight * unplayed_participants_count * min_comparisons
```

- **`0.0` (default)**: neutral — unplayed flags do not alter scores.
- **Negative (`-0.1` to `-2.0`)**: penalizes games that participants haven't played, favoring games everyone already knows.
- **Positive (`+0.1` to `+2.0`)**: boosts games that participants haven't played yet, helping groups surface games to teach or try.

### Rule 4: `PlayRecencyRule` (default weight: `0.5`, range `0.0..2.0`)

Applies a smooth recency cooldown to games logged recently in the group for any of the selected participants (`group_plays`), scaled by `min_comparisons` so rotation stays proportional to preferences:

```text
if game has a logged play for at least one selected participant:
  recency_contribution = -play_recency_weight * min_comparisons / (1 + days_since / 14.0)
else:
  recency_contribution = 0
```

- **Unlogged games**: `0.0` (zero effect until plays are logged).
- **Played today (`0` days ago)**: `-1.0 × weight × min_comparisons` (`-0.5 × min_comparisons` at default `0.5`).
- **Played 7 days ago**: `-0.67 × weight × min_comparisons`.
- **Played 14 days ago (half-life)**: `-0.50 × weight × min_comparisons`.
- **Played 30 days ago**: `-0.32 × weight × min_comparisons`, fading smoothly toward `0` over time.
- **`play_recency_weight = 0.0`**: turns rotation off for pure preference scoring.

### Final Combined Score & Tiebreakers

```text
total_score = (preference_weight * normalized_preference_sum)
            + (vote_boost_weight * vote_activity_boost_sum)
            + (unplayed_weight * unplayed_count * min_comparisons)
            + (play_recency_weight * play_recency_cooldown)
```

Scores are displayed as clean integers when exact, or rounded to 2 decimal places otherwise. Recommendations are ordered by:

1. `score DESC`
2. `compared_members_count DESC` (among selected participants)
3. `boardgame.name ASC`

---

## 3. Score-Neutral Filters & Clean URLs

- **Only games owned by selected participants** (`owned_only`, ON by default inside **Game filters**): keeps only games marked as owned (`users_owned`) by at least one selected participant. Ownership is strictly a filter and **never** changes preference scores.
- **Metadata filters** (`Boardgames::MetadataFilter`): optional `players`, `max_duration` (fixed select presets: `30`, `45`, `60`, `90`, `120`, `180` min), `min_complexity`, and `max_complexity` bounds backed by cached BGG `stats=1` metadata (shared with personal `/rankings`). When an owner records an `expanded_max_players` override on `/boardgames`, personal `/rankings` honors their override and the Group Game Recommender honors the highest expansion override among tonight's selected participants.
- **Clean query params** (`clean_filter_forms.js`): blank fields and default values (`preference_weight=1`, `vote_boost_weight=0`, `unplayed_weight=0`, `play_recency_weight=0.5`, `owned_only` checked, all participants checked) are omitted from the URL so customized recommender links stay short and shareable (e.g. `?vote_boost_weight=0.5&play_recency_weight=0` or `?owned_only=0`).

---

## 4. Extensibility (Future Rules)

`Groups::Ranker` evaluates an ordered array of rules implementing `#weight` and `#score_for(boardgame_id:, context:)` against a frozen `RankingContext(member_profiles:, min_comparisons:, last_played_by_game_id:, reference_date:)`. Future rules—such as a complexity preference weight—plug directly into `Groups::Ranker` without changing the core engine.
