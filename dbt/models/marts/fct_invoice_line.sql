-- One row per invoice line: one track sold on one invoice.
select
    il.invoice_line_id,
    il.invoice_id,
    il.track_id,
    i.customer_id,
    i.invoice_date,
    il.quantity,
    il.unit_price_usd,
    cast(il.unit_price_usd * il.quantity as decimal(10, 2)) as line_total_usd
from {{ ref('stg_invoice_lines') }} as il
inner join {{ ref('stg_invoices') }} as i on i.invoice_id = il.invoice_id
