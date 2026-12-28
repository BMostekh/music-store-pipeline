-- One row per ISO week, top-level genre and billing country: a complete grid.
-- Every week of ISO years 2009 to 2013 (261 weeks) x 6 top-level genres x 24 countries
-- = 37,584 rows, with zeros where nothing was sold. A model cannot learn from a gap.
--
-- Genre: the restated genre (today's taxonomy, docs/decisions.md 13), rolled up to level 2.
-- Euros: each line converted with its invoice's rate, summed, then rounded per cell.
--   The total is within a few cents of fct_invoice (rounded per invoice); docs/metrics.md.
-- invoice_count: invoices with at least one line in the cell. An invoice with two genres
--   counts in both, so this column does not add up across genres.
-- public_holiday_count: distinct national holiday dates in the week; NULL where no source
--   covers the country (India), with holidays_known = false. Unknown is not zero.
with weeks as (
    select cast(date_week as date) as week_start
    from (
        {{ dbt_utils.date_spine(
            datepart="week",
            start_date="cast('2008-12-29' as date)",
            end_date="cast('2013-12-30' as date)"
        ) }}
    )
),

genres as (
    select node_id as genre_id, name as genre_name
    from {{ ref('dim_genre') }}
    where level = 2 and status = 'active'
),

countries as (
    select country_name, iso2 as country_code, holiday_source <> 'none' as holidays_known
    from {{ ref('country_codes') }}
),

grid as (
    select w.week_start, g.genre_id, g.genre_name, c.country_name, c.country_code, c.holidays_known
    from weeks as w
    cross join genres as g
    cross join countries as c
),

lines as (
    select
        cast(date_trunc('week', lg.invoice_date) as date) as week_start,
        dg.level_2_id                                     as genre_id,
        f.billing_country                                 as country_name,
        lg.invoice_id,
        lg.line_total_usd,
        lg.line_total_usd / f.usd_per_eur                 as line_total_eur_unrounded
    from {{ ref('int_line_genre') }} as lg
    join {{ ref('fct_invoice') }} as f on f.invoice_id = lg.invoice_id
    join {{ ref('dim_genre') }} as dg on dg.node_id = lg.genre_node_restated
),

sales as (
    select
        week_start,
        genre_id,
        country_name,
        sum(line_total_usd)                                   as revenue_usd,
        cast(round(sum(line_total_eur_unrounded), 2) as decimal(10, 2)) as revenue_eur,
        count(distinct invoice_id)                            as invoice_count
    from lines
    group by all
),

holidays as (
    select
        country_code,
        cast(date_trunc('week', holiday_date) as date) as week_start,
        count(distinct holiday_date)                   as holiday_count
    from {{ ref('stg_public_holidays') }}
    where is_national
    group by all
)

select
    gr.week_start,
    cast(gr.week_start + interval 6 day as date)                 as week_end,
    cast(isoyear(gr.week_start) as integer)                      as iso_year,
    cast(weekofyear(gr.week_start) as integer)                   as iso_week,
    gr.genre_id,
    gr.genre_name,
    gr.country_name,
    gr.country_code,
    cast(coalesce(s.revenue_usd, 0) as decimal(10, 2))           as revenue_usd,
    cast(coalesce(s.revenue_eur, 0) as decimal(10, 2))           as revenue_eur,
    cast(coalesce(s.invoice_count, 0) as integer)                as invoice_count,
    gr.holidays_known,
    case when gr.holidays_known then cast(coalesce(h.holiday_count, 0) as integer) end
                                                                 as public_holiday_count
from grid as gr
left join sales as s
    on s.week_start = gr.week_start and s.genre_id = gr.genre_id and s.country_name = gr.country_name
left join holidays as h
    on h.week_start = gr.week_start and h.country_code = gr.country_code
