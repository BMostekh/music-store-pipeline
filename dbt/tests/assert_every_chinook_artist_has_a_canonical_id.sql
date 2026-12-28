{{ config(meta={'check_kind': 'completeness'}) }}
-- Every Chinook artist has exactly one canonical ID in map_artist.
select a.artist_id, count(m.canonical_artist_id) as canonical_ids
from {{ ref('stg_artists') }} as a
left join {{ ref('map_artist') }} as m
    on m.source_system = 'chinook' and m.source_id = cast(a.artist_id as varchar)
group by a.artist_id
having count(m.canonical_artist_id) <> 1
