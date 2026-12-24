-- Step 3 and 5: decide every scored pair.
--   exact:     equal normalised names (MusicBrainz: exact_top_score when one same-name candidate clearly wins)
--   fuzzy:     Jaro-Winkler >= 0.95 and at most 2 edits (spelling variants such as Vercilo / Vercillo)
--   review:    Jaro-Winkler from 0.88 to 0.95, best candidate only: a person decides (seed)
--   no match:  everything else
-- A reviewed decision in the seed always wins over the rules.
{% set auto_jw = 0.95 %}{% set max_edits = 2 %}{% set review_jw = 0.88 %}
with pairs as (
    select chinook_artist_id, canonical_artist_id, source_system, source_id,
           jaro_winkler, edit_distance, is_exact, false as is_ambiguous,
           case when is_exact then 'exact' end as exact_method
    from {{ ref('int_artist_spotify_pairs') }}
    union all
    select chinook_artist_id, canonical_artist_id, source_system, source_id,
           jaro_winkler, edit_distance, is_exact, is_ambiguous, exact_method
    from {{ ref('int_artist_musicbrainz_pairs') }}
),

best as (
    -- Only the best non-exact candidate per artist and source can be fuzzy-matched or reviewed.
    select *, row_number() over (
        partition by chinook_artist_id, source_system, is_exact
        order by jaro_winkler desc, edit_distance, source_id) as rank_in_source
    from pairs
),

decided as (
    select
        b.*,
        r.decision as review_decision,
        case
            when r.decision = 'match'    then 'review'
            when r.decision = 'no_match' then null
            when b.is_exact and not b.is_ambiguous then b.exact_method  -- null for a losing same-name candidate
            when b.is_exact or b.rank_in_source > 1 then null
            -- no fuzzy match when this source already has an exact match for the artist
            when bool_or(b.is_exact) over (partition by b.chinook_artist_id, b.source_system) then null
            when b.jaro_winkler >= {{ auto_jw }} and b.edit_distance <= {{ max_edits }} then 'fuzzy'
        end as match_method,
        r.decision is null and (
            (b.is_exact and b.is_ambiguous)  -- two candidates with the same name: a person picks
            or (not b.is_exact and b.rank_in_source = 1
                and not bool_or(b.is_exact) over (partition by b.chinook_artist_id, b.source_system)
                and b.jaro_winkler >= {{ review_jw }}
                and not (b.jaro_winkler >= {{ auto_jw }} and b.edit_distance <= {{ max_edits }}))
        ) as needs_review
    from best as b
    left join {{ ref('artist_review_decisions') }} as r
        on r.chinook_artist_id = b.chinook_artist_id
        and r.source_system = b.source_system
        and r.source_id = b.source_id
)

select * from decided
