-- One row per track, with album, artist, genre and media type flattened in.
select
    t.track_id,
    t.track_name,
    t.album_id,
    al.album_title,
    al.artist_id,
    ar.artist_name,
    t.genre_id,
    g.genre_name,
    t.media_type_id,
    m.media_type_name,
    t.composer,
    t.milliseconds,
    t.list_price_usd
from {{ ref('stg_tracks') }} as t
left join {{ ref('stg_albums') }} as al on al.album_id = t.album_id
left join {{ ref('stg_artists') }} as ar on ar.artist_id = al.artist_id
left join {{ ref('stg_genres') }} as g on g.genre_id = t.genre_id
left join {{ ref('stg_media_types') }} as m on m.media_type_id = t.media_type_id
