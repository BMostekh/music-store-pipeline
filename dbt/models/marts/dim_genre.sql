-- The genre taxonomy in flattened form: one row per node, one column per level.
-- A node above level 4 repeats itself in the deeper columns ("filled down"), so a
-- group by any level column still counts every track once.
select
    node_id,
    parent_id,
    name,
    level,
    status,
    depth,
    {% for k in range(1, 5) %}
    id_path[least({{ k }}, len(id_path))]   as level_{{ k }}_id,
    name_path[least({{ k }}, len(name_path))] as level_{{ k }}_name{{ "," if not loop.last }}
    {% endfor %}
from {{ ref('int_genre_paths') }}
