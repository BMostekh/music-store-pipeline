-- Rule 1: every track is part of exactly one album, and that album exists.
select t.track_id, count(e.to_id) as albums
from {{ ref('stg_tracks') }} as t
left join {{ ref('rel_edges') }} as e
    on e.from_id = 'track:' || t.track_id and e.relationship_type = 'part_of_album' and e.valid_to is null
    and e.to_id in (select 'album:' || album_id from {{ ref('stg_albums') }})
group by t.track_id
having count(e.to_id) <> 1
