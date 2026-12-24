-- Rule 4: the taxonomy has exactly one root (a node with no parent).
select count(*) as roots
from {{ ref('genre_hierarchy') }}
where parent_id is null
having count(*) <> 1
