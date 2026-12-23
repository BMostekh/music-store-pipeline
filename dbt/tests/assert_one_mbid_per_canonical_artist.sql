-- A canonical artist links to at most one MusicBrainz artist: two MBIDs would mean we merged
-- two real artists, or matched one to two. Returns the canonical artists with more than one.
select canonical_artist_id, count(*) as mbids
from {{ ref('map_artist') }}
where source_system = 'musicbrainz'
group by canonical_artist_id
having count(*) > 1
