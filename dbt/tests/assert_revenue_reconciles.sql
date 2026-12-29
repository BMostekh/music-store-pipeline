-- Total dollars must be the same in raw, in fct_invoice and in fct_invoice_line.
-- Returns a row (a failure) if any two differ at two decimals.
with totals as (
    select
        (select round(sum(Total), 2) from {{ source('raw', 'Invoice') }}) as raw_total,
        (select round(sum(revenue_usd), 2) from {{ ref('fct_invoice') }}) as invoice_total,
        (select round(sum(line_total_usd), 2) from {{ ref('fct_invoice_line') }}) as line_total
)
select *
from totals
where raw_total <> invoice_total or raw_total <> line_total
