-- One row per customer and ISO week: features a model may use to predict next week.
--
-- Point in time: the row for a week may only use invoices dated on or before week_end
-- (the Sunday). Every feature is a window over earlier rows of the same customer, ordered
-- by week, so a later invoice can never reach an earlier row. The test
-- assert_no_feature_uses_a_later_invoice recomputes the features straight from fct_invoice
-- with a date filter and must find no difference.
--
-- Weeks: all 261 ISO weeks of 2009 to 2013 for every customer (59 x 261 = 15,399 rows).
-- Customer: the customer ID only; attributes that change (SCD2) are left to the consumer.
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

customers as (
    select distinct customer_id from {{ ref('fct_invoice') }}
),

weekly as (
    select
        customer_id,
        cast(date_trunc('week', invoice_date) as date) as week_start,
        sum(revenue_usd)                                 as revenue_usd,
        count(*)                                       as invoice_count,
        max(invoice_date)                              as last_invoice_date
    from {{ ref('fct_invoice') }}
    group by all
),

grid as (
    select
        c.customer_id,
        w.week_start,
        cast(w.week_start + interval 6 day as date) as week_end,
        coalesce(wk.revenue_usd, 0)                 as revenue_usd,
        coalesce(wk.invoice_count, 0)               as invoice_count,
        wk.last_invoice_date
    from customers as c
    cross join weeks as w
    left join weekly as wk on wk.customer_id = c.customer_id and wk.week_start = w.week_start
)

select
    customer_id,
    week_start,
    week_end                                                                as as_of_date,
    cast(sum(revenue_usd) over last_12 as decimal(10, 2))                   as revenue_last_12_weeks_usd,
    cast(sum(invoice_count) over last_12 as integer)                        as invoices_last_12_weeks,
    cast(sum(revenue_usd) over to_date as decimal(10, 2))                   as revenue_to_date_usd,
    cast(sum(invoice_count) over to_date as integer)                        as invoices_to_date,
    max(last_invoice_date) over to_date                                     as last_invoice_date,
    {{ dbt.datediff('max(last_invoice_date) over to_date', 'week_end', 'day') }}          as days_since_last_invoice
from grid
window
    last_12 as (partition by customer_id order by week_start rows between 11 preceding and current row),
    to_date as (partition by customer_id order by week_start rows between unbounded preceding and current row)
