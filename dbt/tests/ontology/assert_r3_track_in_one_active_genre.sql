-- Rule 3: every track belongs to exactly one genre, and that genre is a node of the taxonomy.
-- (A retired genre is allowed here: the source still uses it; the crosswalk restates it.)
select t.track_id, count(g.node_id) as genres
from {{ ref('stg_tracks') }} as t
left join {{ ref('rel_edges') }} as e
    on e.from_id = 'track:' || t.track_id and e.relationship_type = 'belongs_to_genre' and e.valid_to is null
left join {{ ref('genre_hierarchy') }} as g on e.to_id = 'genre:' || g.node_id
group by t.track_id
having count(g.node_id) <> 1
