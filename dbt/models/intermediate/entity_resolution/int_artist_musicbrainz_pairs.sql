-- Step 3 for MusicBrainz: the search already did the blocking (up to 5 candidates per artist).
-- When several candidates have exactly the same normalised name (two bands called "Accept"):
--   the top one is matched only if MusicBrainz scores it 100 and the next same-name candidate
--   at least 15 lower (method exact_top_score); otherwise all of them go to review.
with pairs as (
    select
        c.artist_id                                              as chinook_artist_id,
        c.canonical_artist_id,
        'musicbrainz'                                            as source_system,
        m.mbid                                                   as source_id,
        m.mb_name,
        m.mb_score,
        m.candidate_rank,
        jaro_winkler_similarity(c.name_normalized, m.name_normalized) as jaro_winkler,
        levenshtein(c.name_normalized, m.name_normalized)        as edit_distance,
        c.name_normalized = m.name_normalized                    as is_exact
    from {{ ref('int_artist_clusters') }} as c
    join {{ ref('stg_musicbrainz_candidates') }} as m on m.chinook_artist_id = c.artist_id
),

exact_ranked as (
    select *,
        count(*) filter (where is_exact) over (partition by chinook_artist_id) as exact_candidates,
        case when is_exact then row_number() over (
            partition by chinook_artist_id, is_exact order by mb_score desc, candidate_rank) end as exact_rank,
        case when is_exact then lead(mb_score) over (
            partition by chinook_artist_id, is_exact order by mb_score desc, candidate_rank) end as next_exact_score
    from pairs
)

select
    * exclude (next_exact_score),
    case
        when not is_exact then null
        when exact_candidates = 1 then 'exact'
        when exact_rank = 1 and mb_score = 100 and next_exact_score <= 85 then 'exact_top_score'
    end as exact_method,
    is_exact and exact_candidates > 1
        and not bool_or(exact_rank = 1 and mb_score = 100 and next_exact_score <= 85)
            over (partition by chinook_artist_id) as is_ambiguous
from exact_ranked
