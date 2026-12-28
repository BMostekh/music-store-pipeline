-- fct_invoice, version 1 (contract 1.0.0), DEPRECATED: removed after 2027-03-31.
-- Kept as a view over version 2, with the old column names, so consumers can move to
-- version 2 in their own time. Nothing is computed here: one definition, two shapes.
select
    invoice_id,
    customer_id,
    invoice_date,
    billing_country,
    line_count,
    distinct_track_count,
    revenue_usd as total_usd,
    usd_per_eur,
    rate_date,
    revenue_eur as total_eur
from {{ ref('fct_invoice', v=2) }}
