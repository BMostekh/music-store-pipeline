-- Change drill (taxonomy version 2): Science Fiction (18) and Sci Fi & Fantasy (20) merged into 201.
-- In every year, 18 + 20 "as it was" must equal 201 "restated": restating moves revenue, it never
-- creates or loses any. Returns the years where that fails.
with by_year as (
    select invoice_year,
           sum(revenue_as_it_was_usd) filter (where node_id in (18, 20)) as old_genres_as_it_was,
           sum(revenue_restated_usd)  filter (where node_id = 201)       as merged_restated
    from {{ ref('rpt_genre_revenue_year') }}
    where level = 4
    group by invoice_year
)
select * from by_year
where coalesce(old_genres_as_it_was, 0) <> coalesce(merged_restated, 0)
