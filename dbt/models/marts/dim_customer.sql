-- One row per version of a customer (SCD type 2), built on the snapshot.
-- valid_from is when dbt first saw this version, not when the change really happened:
-- the source has no "last modified" column. See docs/design.md.
select
    {{ dbt_utils.generate_surrogate_key(['customer_id', 'dbt_valid_from']) }} as customer_key,
    customer_id,
    first_name,
    last_name,
    company,
    address,
    city,
    state,
    country,
    postal_code,
    phone,
    email,
    support_rep_id,
    dbt_valid_from                as valid_from,
    dbt_valid_to                  as valid_to,
    dbt_valid_to is null          as is_current
from {{ ref('snap_customers') }}
