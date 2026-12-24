# Entity resolution: one artist, one ID

Chinook, Spotify and MusicBrainz each describe artists in their own way. Entity resolution
decides which records describe the same real artist, and gives that artist one ID. It runs in dbt
between staging and the marts (`dbt/models/intermediate/entity_resolution/`), and its output is tables.

## The five steps

1. **Standardise.** One macro, `normalize_name` (`dbt/macros/normalize_name.sql`), used for every
   source:
   - lower case, accents removed: `Antônio` → `antonio`
   - a featured artist is dropped: `Santana Feat. Eric Clapton` → `santana`
   - `&` becomes `and`
   - other punctuation becomes a space, spaces collapsed: `AC/DC` → `ac dc`
   - a leading "the" is dropped: `The Black Crowes` → `black crowes`
2. **Block.** Compare only plausible pairs. For Spotify: names with the same first normalised word,
   which gives 2,859 pairs instead of 275 × 29,858 = 8,210,950. For MusicBrainz, the search API
   already blocks: up to 5 candidates per artist.
3. **Match.**
   - `exact`: equal normalised names.
   - `exact_top_score` (MusicBrainz only): several candidates have the same name, and one clearly
     wins (score 100, the next same-name candidate 85 or lower).
   - `fuzzy`: Jaro-Winkler similarity of at least 0.95 **and** at most 2 letters different.
   - review: Jaro-Winkler from 0.88 to 0.95 (best candidate only), or same-name candidates with no
     clear winner. Nothing is matched until a person decides.
4. **Cluster.** Chinook records with the same normalised name are one artist: the 9 Santana
   credits and the 3 R.E.M. credits. The canonical ID is `ca_` plus the smallest Chinook ID in the
   group (`ca_0059` for Santana). It never changes while Chinook keeps its IDs, and it is never reused.
5. **Review.** `rpt_artist_review_queue` lists undecided pairs. Decisions go into
   `dbt/seeds/artist_review_decisions.csv`; the next run applies them, and a decision always wins
   over the rules.

## Why the threshold is 0.95 with at most 2 edits

Between 0.88 and 0.95, almost every pair was two different artists: `Christopher O'Riley` and
`Christopher Coe` (0.934), `Dennis Chambers` and `Dennis Schober` (0.931), or a combined credit
against one member, such as `Berliner Philharmoniker & Hans Rosbaud` against `Berliner Philharmoniker`.
Of the 20 most similar pairs we read, 1 was a real match (`Jorge Ben` and `Jorge Ben Jor`, the same
person under a later name). Above 0.95 with at most 2 edits, the only pair was a spelling variant:
`Jorge Vercilo` and `Jorge Vercillo`.

A wrong merge is worse than a missed match: it silently mixes two artists' numbers. So the rule
prefers precision: fuzzy similarity alone never merges.

## Outputs

| Table | One row is |
| --- | --- |
| `map_artist` | one source record (`source_system`, `source_id`) with its `canonical_artist_id`, `match_method`, `confidence`, `valid_from` |
| `dim_artist_canonical` | one real artist: name from Chinook, MBID from MusicBrainz, number of Spotify names |
| `rpt_artist_review_queue` | one undecided pair |
| `rpt_artist_match_rate` | matches per source and method |

Tests: one source record maps to one canonical ID (`map_artist`), every Chinook artist has a canonical
ID, and a canonical artist has at most one MBID.

## Match rates

From `rpt_artist_match_rate`, 24 Dec 2026, out of 275 Chinook artists:

| Source | Method | Artists | Share |
| --- | --- | --- | --- |
| Spotify | exact | 140 | 50.9% |
| Spotify | fuzzy | 1 | 0.4% |
| Spotify | review | 1 | 0.4% |
| **Spotify** | **any** | **142** | **51.6%** |
| MusicBrainz | exact | 159 | 57.8% |
| MusicBrainz | exact_top_score | 27 | 9.8% |
| **MusicBrainz** | **any** | **186** | **67.6%** |

The 275 records form 265 canonical artists: 186 have an MBID, 132 have at least one Spotify name,
and 126 are linked in all three sources.

Still waiting for review (`rpt_artist_review_queue`): 29 Spotify pairs (29 artists) and 15
MusicBrainz pairs (6 artists: Passengers, BackBeat, The Office, Xis, Los Hermanos, Jorge Ben).

Most misses are combined credits ("Orchestra & Conductor"): they are one entity in Chinook but
two in the other sources, and the rules never split them on purpose.
