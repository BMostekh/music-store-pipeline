-- Dollars in the weekly table must add up to fct_invoice exactly ($2,328.60).
select
    (select sum(revenue_usd) from {{ ref('gold_weekly_genre_country') }}) as weekly_usd,
    (select sum(revenue_usd) from {{ ref('fct_invoice') }})               as invoice_usd
where weekly_usd <> invoice_usd
