{{ config(severity='warn', meta={'check_kind': 'completeness'}) }}
-- Severity "warn": freshness of the raw layer. Chinook does not grow, but the loads should
-- still run: a raw table whose last load is more than 30 days old is a late file.
select table_name, max(loaded_at) as last_loaded_at
from {{ source('raw', 'load_manifest') }}
group by table_name
having max(loaded_at) < now() - interval 30 day
