-- Spotify tracks that pass the row rules, typed. Rows that fail go to qrt_spotify_tracks
-- instead (quarantine): the good rows continue, the bad ones wait for a person to look.
-- The rules are in one macro, so this model and the quarantine can never disagree.
select
    column00                            as source_row,
    track_id,
    artists,
    album_name,
    track_name,
    cast(popularity as integer)         as popularity,
    cast(duration_ms as integer)        as duration_ms,
    explicit = 'True'                   as is_explicit,
    cast(tempo as double)               as tempo,
    cast(time_signature as integer)     as time_signature,
    track_genre
from {{ source('raw', 'spotify_tracks') }}
where {{ spotify_row_problem() }} is null
