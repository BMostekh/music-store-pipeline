{{ config(severity='warn', meta={'check_kind': 'semantic'}) }}
-- Severity "warn": a tempo of 0 is odd but not wrong. 157 tracks today, 138 of them in
-- the genre "sleep" (white noise has no beat). Worth a look, not worth stopping for.
select source_row, track_genre, tempo
from {{ ref('stg_spotify_tracks') }}
where tempo = 0
