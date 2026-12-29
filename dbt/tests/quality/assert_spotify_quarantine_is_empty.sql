{{ config(severity='warn', meta={'check_kind': 'semantic', 'severity_level': 'quarantine'}) }}
-- Severity "quarantine": bad rows were moved aside and the good rows went on, so the run
-- does not stop. This check only reports how many rows wait in qrt_spotify_tracks.
-- Today: 1 (source row 65900: no artist, album or track name, and a duration of 0).
select problem, source_row, track_id
from (select problem, column00 as source_row, track_id from {{ ref('qrt_spotify_tracks') }})
