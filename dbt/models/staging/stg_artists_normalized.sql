-- Chinook artists with the normalised name used for matching.
select artist_id, artist_name, {{ normalize_name('artist_name') }} as name_normalized
from {{ ref('stg_artists') }}
