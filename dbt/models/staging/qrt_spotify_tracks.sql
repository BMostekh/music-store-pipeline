-- Quarantine: Spotify rows that break a row rule, unchanged, with the first rule broken.
-- Nothing downstream reads this table. The check assert_spotify_quarantine_is_empty
-- (severity "quarantine") reports how many rows are waiting here.
select
    {{ spotify_row_problem() }} as problem,
    *
from {{ source('raw', 'spotify_tracks') }}
where {{ spotify_row_problem() }} is not null
