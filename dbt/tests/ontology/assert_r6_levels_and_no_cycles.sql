-- Rule 6: every node can be reached from the root (so there are no cycles and no orphans),
-- and its level is one more than its parent's: level = depth on the path from the root.
select g.node_id, g.level, p.depth
from {{ ref('genre_hierarchy') }} as g
left join {{ ref('int_genre_paths') }} as p on p.node_id = g.node_id
where p.node_id is null or p.depth <> g.level
