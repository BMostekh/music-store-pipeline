-- Checkpoint 1 of P4: every raw table holds exactly the expected number of rows.
-- The expected counts live in the seed expected_raw_counts, not in anyone's head. Runs on both
-- targets, so it proves the Databricks load (COPY INTO) and the DuckDB load the same way.
-- Returns one row per table whose count differs, or that is missing from the seed.
{{ config(meta={'check_kind': 'completeness'}) }}

{% set tables = ['Album', 'Artist', 'Customer', 'Employee', 'Genre', 'Invoice', 'InvoiceLine',
                 'MediaType', 'Track', 'rates'] %}

with actual as (
    {% for t in tables %}
    select '{{ t }}' as table_name, count(*) as actual_rows from {{ source('raw', t) }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
)

select a.table_name, e.expected_rows, a.actual_rows
from actual as a
left join {{ ref('expected_raw_counts') }} as e on e.table_name = a.table_name
where e.expected_rows is null or e.expected_rows != a.actual_rows
