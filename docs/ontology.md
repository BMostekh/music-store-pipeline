# Ontology: things, relationships and the rules they obey

A taxonomy only knows "belongs to" (Heavy Metal belongs to Metal). An ontology adds other kinds
of relationship, and rules that must always hold. The rules test business meaning, not types:
a track with two albums has valid types and wrong meaning.

## Things

| Kind | ID in `rel_edges` | Comes from |
|---|---|---|
| Track | `track:<TrackId>` | Chinook |
| Album | `album:<AlbumId>` | Chinook |
| Artist | `artist:<ArtistId>` | Chinook |
| Genre | `genre:<node_id>` | the taxonomy seed (`dbt/seeds/genre_hierarchy.csv`); 1 to 25 are Chinook's genres |

## Relationships

`analytics_marts.rel_edges` holds one row per relationship: `from_id`, `to_id`,
`relationship_type`, `valid_from`, `valid_to` (empty while still true).

| Type | From → to | Valid from |
|---|---|---|
| `part_of_album` | track → album | first load of the catalogue (Chinook has no change dates) |
| `performed_by` | album → artist (the main artist) | first load of the catalogue |
| `belongs_to_genre` | track → genre | first load of the catalogue |
| `child_of` | genre → parent genre | the taxonomy snapshot, so changes keep their history |

## Rules

Each rule has a test in `dbt/tests/ontology/`. `dbt build` fails if one breaks.

| # | Rule | Test |
|---|---|---|
| 1 | A track is part of exactly one album, and the album exists | `assert_r1_track_in_one_album` |
| 2 | An album has exactly one main artist, and the artist exists | `assert_r2_album_has_one_main_artist` |
| 3 | A track belongs to exactly one genre, and the genre is a node of the taxonomy | `assert_r3_track_in_one_active_genre` |
| 4 | The taxonomy has exactly one root | `assert_r4_one_root` |
| 5 | Every active genre except the root has exactly one parent, and the parent is active | `assert_r5_one_active_parent` |
| 6 | Every genre can be reached from the root (no cycles, no orphans), and its level is its parent's plus one | `assert_r6_levels_and_no_cycles` |

Rule 3 allows a retired genre: the source still labels tracks with it, and the crosswalk restates
it (decision 13).

## Seen failing on purpose

Rock's parent was changed from the root to Heavy Metal, a cycle (Rock → Metal → Heavy Metal → Rock).
`assert_r6_levels_and_no_cycles` failed with 6 rows: Rock and the 5 genres under it could no longer
be reached from the root. Rule 4 still passed, because the root itself was untouched. Only the seed
was loaded and only the tests were run, so the broken version never reached the snapshot.
