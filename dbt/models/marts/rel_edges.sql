-- Relationships between things in the catalogue, as edges: from -> to, with a type and
-- the period it was true. IDs carry a prefix (track:1, album:1, artist:1, genre:1) so
-- they are unique across kinds.
--
-- Chinook has no change dates, so catalogue edges are valid from the first load of the
-- catalogue and still open. Genre edges come from the taxonomy snapshot, so they keep history.
with first_load as (
    select min(loaded_at) as loaded_at
    from {{ source('raw', 'load_manifest') }}
    where table_name = 'raw.Track'
)

select 'track:' || t.track_id as from_id, 'album:' || t.album_id as to_id, 'part_of_album' as relationship_type,
       fl.loaded_at as valid_from, cast(null as timestamptz) as valid_to
from {{ ref('stg_tracks') }} as t cross join first_load as fl

union all

select 'album:' || a.album_id, 'artist:' || a.artist_id, 'performed_by', fl.loaded_at, null
from {{ ref('stg_albums') }} as a cross join first_load as fl

union all

select 'track:' || t.track_id, 'genre:' || t.genre_id, 'belongs_to_genre', fl.loaded_at, null
from {{ ref('stg_tracks') }} as t cross join first_load as fl

union all

select 'genre:' || s.node_id, 'genre:' || s.parent_id, 'child_of', s.dbt_valid_from, s.dbt_valid_to
from {{ ref('snap_genre_hierarchy') }} as s
where s.parent_id is not null and s.status = 'active'
