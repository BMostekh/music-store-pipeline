-- Every source record of an artist, with the one canonical artist it belongs to.
-- One row per source system and source ID: a test fails if one maps to two canonical IDs.
with loads as (
    select
        (select min(loaded_at) from {{ source('raw', 'load_manifest') }} where table_name = 'raw.Artist')             as chinook_at,
        (select min(_loaded_at) from {{ source('raw', 'spotify_tracks') }})                                            as spotify_at,
        (select min(_loaded_at) from {{ source('raw', 'musicbrainz_artist_search') }})                                 as musicbrainz_at
)

select
    'chinook'                       as source_system,
    cast(c.artist_id as varchar)    as source_id,
    c.canonical_artist_id,
    'source'                        as match_method,
    1.0                             as confidence,
    l.chinook_at                    as valid_from
from {{ ref('int_artist_clusters') }} as c
cross join loads as l

union all

select
    d.source_system,
    d.source_id,
    d.canonical_artist_id,
    -- several Chinook records of one artist (Santana, Santana Feat. ...) can find the same
    -- source record: keep one row, with the strongest method
    case
        when bool_or(d.match_method = 'review') then 'review'
        when bool_or(d.match_method = 'exact') then 'exact'
        when bool_or(d.match_method = 'exact_top_score') then 'exact_top_score'
        else 'fuzzy'
    end as match_method,
    case
        when bool_or(d.match_method in ('review', 'exact', 'exact_top_score')) then 1.0
        else max(round(d.jaro_winkler, 3))
    end as confidence,
    min(case
        when d.match_method = 'review' then cast(r.decided_on as timestamptz)
        when d.source_system = 'spotify' then l.spotify_at
        else l.musicbrainz_at
    end) as valid_from
from {{ ref('int_artist_match_decisions') }} as d
cross join loads as l
left join {{ ref('artist_review_decisions') }} as r
    on r.chinook_artist_id = d.chinook_artist_id and r.source_system = d.source_system and r.source_id = d.source_id
where d.match_method is not null
group by d.source_system, d.source_id, d.canonical_artist_id
