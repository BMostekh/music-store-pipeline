-- How many of the Chinook artists each source matched, and by which method.
-- A higher rate is not better: a wrong merge is worse than a missed match.
with chinook as (
    select count(*) as artists from {{ ref('stg_artists') }}
),

matched as (
    select d.source_system, d.match_method, count(distinct d.chinook_artist_id) as artists
    from {{ ref('int_artist_match_decisions') }} as d
    where d.match_method is not null
    group by all
),

per_source as (
    select source_system, 'any' as match_method, count(distinct chinook_artist_id) as artists
    from {{ ref('int_artist_match_decisions') }}
    where match_method is not null
    group by all
)

select m.source_system, m.match_method, m.artists,
       round(100.0 * m.artists / c.artists, 1) as pct_of_chinook_artists
from (select * from matched union all select * from per_source) as m
cross join chinook as c
order by m.source_system, m.match_method = 'any', m.artists desc
