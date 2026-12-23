-- For each invoice, the last ECB rate published on or before the invoice date.
-- Weekends and holidays have no rate, so a Saturday invoice gets Friday's rate.
-- Never a later rate: it was not known on the invoice date (point-in-time correctness).
with candidates as (
    select
        i.invoice_id,
        i.invoice_date,
        r.rate_date,
        r.usd_per_eur
    from {{ ref('stg_invoices') }} as i
    inner join {{ ref('stg_rates') }} as r
        on r.rate_date <= i.invoice_date
)

select
    invoice_id,
    invoice_date,
    rate_date,
    usd_per_eur
from candidates
qualify row_number() over (partition by invoice_id order by rate_date desc) = 1
