-- One row per distinct artist name in the Spotify Tracks Dataset.
-- The dataset has no artist IDs: the "artists" field lists names separated by ";".
-- So the name itself, exactly as written, is the Spotify source ID.
select
    artist_name                       as spotify_artist_name,
    {{ normalize_name('artist_name') }} as name_normalized,
    count(*)                          as track_rows
from (
    select trim(unnest(string_split(artists, ';'))) as artist_name
    from {{ source('raw', 'spotify_tracks') }}
    where artists is not null
)
where artist_name <> ''
group by artist_name
