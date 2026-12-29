-- P1 question 4 on the marts: revenue per year, now also in euros.
select year(invoice_date) as invoice_year, sum(revenue_usd) as revenue_usd, sum(revenue_eur) as revenue_eur
from analytics_marts.fct_invoice
group by invoice_year
order by invoice_year;
