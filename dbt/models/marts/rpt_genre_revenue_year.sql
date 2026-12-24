-- Revenue per year and genre node, "as it was" and "restated", at every level of the taxonomy.
-- One row per year, level and node at that level.
with lines as (
    select * from {{ ref('int_line_genre') }}
),

{% for view in ['as_it_was', 'restated'] %}
{{ view }} as (
    {% for k in range(1, 5) %}
    select l.invoice_year, {{ k }} as level, g.level_{{ k }}_id as node_id, g.level_{{ k }}_name as node_name,
           sum(l.line_total_usd) as revenue_usd
    from lines as l
    join {{ ref('dim_genre') }} as g on g.node_id = l.genre_node_{{ view }}
    group by all
    {{ "union all" if not loop.last }}
    {% endfor %}
),
{% endfor %}

keys as (
    select invoice_year, level, node_id, node_name from as_it_was
    union
    select invoice_year, level, node_id, node_name from restated
)

select
    k.invoice_year,
    k.level,
    k.node_id,
    k.node_name,
    coalesce(a.revenue_usd, 0) as revenue_as_it_was_usd,
    coalesce(r.revenue_usd, 0) as revenue_restated_usd
from keys as k
left join as_it_was as a using (invoice_year, level, node_id)
left join restated as r using (invoice_year, level, node_id)
