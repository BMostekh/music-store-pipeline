-- The golden record: one row per real artist, with what each source knows about it.
-- The name comes from Chinook (the store's own catalogue); the MBID from MusicBrainz.
with members as (
    -- the name is the shortest in the group ("R.E.M.", not "R.E.M. Feat. Kate Pearson");
    -- the ID still comes from the smallest Chinook ID, so it does not move if names change
    select canonical_artist_id,
           arg_min(artist_name, [length(artist_name), artist_id]) as canonical_name,
           count(*) as chinook_records
    from {{ ref('int_artist_clusters') }}
    group by canonical_artist_id
),

matches as (
    select
        canonical_artist_id,
        count(*) filter (where source_system = 'spotify')     as spotify_names,
        min(source_id) filter (where source_system = 'musicbrainz') as mbid,
        count(distinct source_system)                          as other_sources
    from {{ ref('map_artist') }}
    where source_system <> 'chinook'
    group by canonical_artist_id
)

select
    m.canonical_artist_id,
    m.canonical_name,
    m.chinook_records,
    coalesce(x.spotify_names, 0)      as spotify_names,
    x.mbid,
    1 + coalesce(x.other_sources, 0)  as source_count
from members as m
left join matches as x using (canonical_artist_id)
