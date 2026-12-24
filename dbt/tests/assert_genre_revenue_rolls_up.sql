-- At every level of the taxonomy, in both views, revenue must add up to the P1 total.
-- Returns the levels that do not; no rows means the test passes.
select level, sum(revenue_as_it_was_usd) as as_it_was, sum(revenue_restated_usd) as restated
from {{ ref('rpt_genre_revenue_year') }}
group by level
having sum(revenue_as_it_was_usd) <> 2328.60 or sum(revenue_restated_usd) <> 2328.60
