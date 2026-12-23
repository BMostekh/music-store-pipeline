-- Rule 5: every active genre except the root has exactly one current parent,
-- and that parent exists and is active.
select g.node_id, count(p.node_id) as parents
from {{ ref('genre_hierarchy') }} as g
left join {{ ref('rel_edges') }} as e
    on e.from_id = 'genre:' || g.node_id and e.relationship_type = 'child_of' and e.valid_to is null
left join {{ ref('genre_hierarchy') }} as p on e.to_id = 'genre:' || p.node_id and p.status = 'active'
where g.status = 'active' and g.parent_id is not null
group by g.node_id
having count(p.node_id) <> 1
