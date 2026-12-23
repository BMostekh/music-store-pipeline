-- P1 question 6 on the marts.
select t.genre_name as genre, sum(l.line_total_usd) as revenue_usd
from analytics_marts.fct_invoice_line as l
join analytics_marts.dim_track as t on t.track_id = l.track_id
group by t.genre_id, t.genre_name
order by revenue_usd desc, genre
limit 5;
