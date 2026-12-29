-- Point-in-time check for feat_customer_week. Recompute every feature straight from
-- fct_invoice, using only invoices dated on or before the row's as_of_date, and compare.
-- A feature that "sees the future" (an invoice after as_of_date) shows up as a difference.
with recomputed as (
    select
        f.customer_id,
        f.week_start,
        coalesce(sum(i.revenue_usd) filter (where i.invoice_date >= f.week_start - interval 77 day), 0)
                                        as revenue_last_12_weeks_usd,
        coalesce(sum(i.revenue_usd), 0) as revenue_to_date_usd,
        max(i.invoice_date)             as last_invoice_date
    from {{ ref('feat_customer_week') }} as f
    left join {{ ref('fct_invoice') }} as i
        on i.customer_id = f.customer_id and i.invoice_date <= f.as_of_date
    group by all
)

select f.customer_id, f.week_start, f.as_of_date,
       f.revenue_last_12_weeks_usd, r.revenue_last_12_weeks_usd as expected_last_12,
       f.revenue_to_date_usd, r.revenue_to_date_usd as expected_to_date,
       f.last_invoice_date, r.last_invoice_date as expected_last_invoice
from {{ ref('feat_customer_week') }} as f
join recomputed as r on r.customer_id = f.customer_id and r.week_start = f.week_start
where f.revenue_last_12_weeks_usd <> r.revenue_last_12_weeks_usd
   or f.revenue_to_date_usd <> r.revenue_to_date_usd
   or f.last_invoice_date is distinct from r.last_invoice_date
   or f.last_invoice_date > f.as_of_date
