-- Rule 2: every album has exactly one main artist, and that artist exists.
select a.album_id, count(e.to_id) as artists
from {{ ref('stg_albums') }} as a
left join {{ ref('rel_edges') }} as e
    on e.from_id = 'album:' || a.album_id and e.relationship_type = 'performed_by' and e.valid_to is null
    and e.to_id in (select 'artist:' || artist_id from {{ ref('stg_artists') }})
group by a.album_id
having count(e.to_id) <> 1
