-- fct_invoice, version 2 (contract 2.0.0): one row per invoice.
-- Euros = dollars / rate (USD per EUR), rounded per invoice.
-- Breaking change from version 1: total_usd and total_eur are now revenue_usd and
-- revenue_eur, the names in docs/metrics.md. Version 1 stays available as a view until
-- its deprecation date (docs/contracts.md).
with lines as (
    select
        invoice_id,
        count(*)                 as line_count,
        count(distinct track_id) as distinct_track_count
    from {{ ref('stg_invoice_lines') }}
    group by invoice_id
)

select
    i.invoice_id,
    i.customer_id,
    i.invoice_date,
    i.billing_country,
    coalesce(l.line_count, 0)                                  as line_count,
    coalesce(l.distinct_track_count, 0)                        as distinct_track_count,
    i.total_usd                                                as revenue_usd,
    r.usd_per_eur,
    r.rate_date,
    cast(round(i.total_usd / r.usd_per_eur, 2) as decimal(10, 2)) as revenue_eur
from {{ ref('stg_invoices') }} as i
left join lines as l on l.invoice_id = i.invoice_id
left join {{ ref('int_invoice_rates') }} as r on r.invoice_id = i.invoice_id
