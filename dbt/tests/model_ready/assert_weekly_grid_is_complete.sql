{{ config(meta={'check_kind': 'completeness'}) }}
-- The weekly table must be a complete grid: every ISO week x top-level genre x billing
-- country exactly once. The expected size is counted from the sources, not from the
-- table itself: 261 weeks (2008-12-29 to 2013-12-23) x active level-2 genres x countries.
-- (unique_combination_of_columns in the YAML catches duplicates; this catches gaps.)
with expected as (
    select
        (select datediff('week', date '2008-12-29', date '2013-12-30'))                          as weeks,
        (select count(*) from {{ ref('dim_genre') }} where level = 2 and status = 'active')     as genres,
        (select count(distinct billing_country) from {{ ref('fct_invoice') }})                  as countries
),

actual as (
    select count(*) as row_count from {{ ref('gold_weekly_genre_country') }}
)

select e.weeks, e.genres, e.countries, e.weeks * e.genres * e.countries as expected_rows, a.row_count
from expected as e cross join actual as a
where a.row_count <> e.weeks * e.genres * e.countries
