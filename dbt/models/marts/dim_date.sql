-- One row per calendar day, generated, not taken from the invoices: days without
-- sales must exist too. 2009-01-01 to 2013-12-31 (the end date is exclusive).
with days as (
    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('2009-01-01' as date)",
        end_date="cast('2014-01-01' as date)"
    ) }}
)

select
    cast(date_day as date)                        as date_day,
    extract(year from date_day)                   as year,
    extract(quarter from date_day)                as quarter,
    extract(month from date_day)                  as month,
    extract(day from date_day)                    as day_of_month,
    extract(isodow from date_day)                 as iso_day_of_week,
    extract(isodow from date_day) in (6, 7)       as is_weekend,
    cast(date_trunc('month', date_day) as date)   as month_start
from days
