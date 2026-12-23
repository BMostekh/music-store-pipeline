-- Each invoice line with its genre node twice:
--   genre_node_as_it_was: the genre in the taxonomy that was valid on the invoice date
--   genre_node_restated:  the genre under today's taxonomy, through the crosswalk
-- Restating lets a series run across a taxonomy change without a false break.
select
    l.invoice_line_id,
    l.invoice_id,
    f.invoice_date,
    year(f.invoice_date) as invoice_year,
    l.line_total_usd,
    t.genre_id as source_genre_id,
    case
        when cw.old_node_id is not null and f.invoice_date >= cw.effective_date then cw.new_node_id
        else t.genre_id
    end as genre_node_as_it_was,
    coalesce(cw.new_node_id, t.genre_id) as genre_node_restated
from {{ ref('fct_invoice_line') }} as l
join {{ ref('fct_invoice') }} as f on f.invoice_id = l.invoice_id
join {{ ref('dim_track') }} as t on t.track_id = l.track_id
left join {{ ref('genre_crosswalk') }} as cw on cw.old_node_id = t.genre_id
