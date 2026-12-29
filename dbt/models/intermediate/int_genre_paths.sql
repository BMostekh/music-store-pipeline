-- Walk the genre taxonomy from the root down, with a recursive CTE.
-- One row per node that the root can reach, with the path of IDs and names above it.
-- A node in a cycle, or cut off from the root, never appears: a test catches that.
with recursive

nodes as (
    select node_id, parent_id, name, level, status from {{ ref('genre_hierarchy') }}
),

paths as (
    select node_id, parent_id, name, level, status,
           1 as depth, {{ array_of('node_id') }} as id_path, {{ array_of('name') }} as name_path
    from nodes
    where parent_id is null

    union all

    select n.node_id, n.parent_id, n.name, n.level, n.status,
           p.depth + 1, array_append(p.id_path, n.node_id), array_append(p.name_path, n.name)
    from nodes as n
    join paths as p on n.parent_id = p.node_id
    where p.depth < 10  -- stops a cycle from running forever
)

select * from paths
