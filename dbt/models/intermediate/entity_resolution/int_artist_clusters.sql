-- Step 4, cluster: Chinook artists with the same normalised name are one real artist.
-- The canonical ID comes from the smallest Chinook ID in the group, so it never changes
-- while Chinook keeps its IDs, and it is never reused (see docs/entity-resolution.md).
select
    artist_id,
    artist_name,
    name_normalized,
    'ca_' || lpad(cast(min(artist_id) over (partition by name_normalized) as varchar), 4, '0') as canonical_artist_id
from {{ ref('stg_artists_normalized') }}
