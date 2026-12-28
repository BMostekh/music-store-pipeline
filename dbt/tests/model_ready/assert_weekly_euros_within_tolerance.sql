{{ config(severity='warn', meta={'check_kind': 'consistency'}) }}
-- Euros are rounded per cell in the weekly table and per invoice in fct_invoice, so the
-- totals may differ by a few cents (EUR 1,733.59 against 1,733.53 today). Allowed: EUR 1.00.
-- Why 1.00: each rounding moves a total by at most half a cent; with about 600 roundings
-- in the weekly cells the worst case is near EUR 3, but in practice they cancel out.
-- A bigger gap means a wrong rate or a lost line, not rounding. Warn, do not block.
select
    (select sum(revenue_eur) from {{ ref('gold_weekly_genre_country') }}) as weekly_eur,
    (select sum(revenue_eur) from {{ ref('fct_invoice') }})               as invoice_eur
where abs(weekly_eur - invoice_eur) > 1.00
