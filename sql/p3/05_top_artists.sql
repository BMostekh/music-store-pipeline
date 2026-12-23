-- P1 question 5 on the marts: the four-table join is now inside dim_track.
select t.artist_name as artist, sum(l.line_total_usd) as revenue_usd
from analytics_marts.fct_invoice_line as l
join analytics_marts.dim_track as t on t.track_id = l.track_id
group by t.artist_id, t.artist_name
order by revenue_usd desc, artist
limit 5;
