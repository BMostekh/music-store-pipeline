-- Steps 2 and 3 for Spotify: block, then score every plausible pair.
-- Block: compare only names with the same first normalised word (2,859 pairs instead of 8.2 million).
-- Exact pairs are kept even across blocks (equal names always share the first word anyway).
select
    c.artist_id                                              as chinook_artist_id,
    c.canonical_artist_id,
    'spotify'                                                as source_system,
    s.spotify_artist_name                                    as source_id,
    jaro_winkler_similarity(c.name_normalized, s.name_normalized) as jaro_winkler,
    levenshtein(c.name_normalized, s.name_normalized)        as edit_distance,
    c.name_normalized = s.name_normalized                    as is_exact
from {{ ref('int_artist_clusters') }} as c
join {{ ref('stg_spotify_artists') }} as s
    on split_part(c.name_normalized, ' ', 1) = split_part(s.name_normalized, ' ', 1)
