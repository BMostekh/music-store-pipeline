-- Uncertain pairs no one has decided yet. Decide them in seeds/artist_review_decisions.csv.
select
    d.chinook_artist_id,
    a.artist_name           as chinook_name,
    d.source_system,
    d.source_id,
    round(d.jaro_winkler, 3) as jaro_winkler,
    d.edit_distance,
    d.is_ambiguous
from {{ ref('int_artist_match_decisions') }} as d
join {{ ref('stg_artists') }} as a on a.artist_id = d.chinook_artist_id
where d.needs_review
