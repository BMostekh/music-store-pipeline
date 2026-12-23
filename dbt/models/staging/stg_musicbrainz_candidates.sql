-- The MusicBrainz search results: up to 5 candidate artists per Chinook artist, best first.
-- Only core fields (CC0): MBID, name, score, type, country.
select
    s.chinook_artist_id,
    c.rank                                   as candidate_rank,
    c.a->>'$.id'                             as mbid,
    c.a->>'$.name'                           as mb_name,
    {{ normalize_name("c.a->>'$.name'") }}   as name_normalized,
    cast(c.a->>'$.score' as integer)         as mb_score,
    c.a->>'$.type'                           as mb_type,
    c.a->>'$.country'                        as mb_country
from {{ source('raw', 'musicbrainz_artist_search') }} as s,
     unnest(cast(s.response->'$.artists' as json[])) with ordinality as c(a, rank)
