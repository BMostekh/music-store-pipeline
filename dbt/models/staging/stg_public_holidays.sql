-- One row per country, date and holiday name, flattened from the Nager.Date responses.
--
-- Two kinds of repeats are removed here, never in raw:
--   - the same holiday listed twice in one country's list (once per group of regions);
--   - an observed date that sits in two yearly lists (New Year's Day 2011 in the US was
--     observed on 2010-12-31, which the 2011 list holds).
-- is_national: true if any listing of the holiday holds in the whole country ("global").
-- Only national holidays count in the weekly table; regional ones are kept for reference.
with listed as (
    select
        country_code,
        list_year,
        unnest(from_json(response, '["JSON"]')) as holiday
    from {{ source('raw', 'public_holidays') }}
)

select
    country_code,
    cast(holiday ->> 'date' as date)               as holiday_date,
    holiday ->> 'name'                             as holiday_name,
    max(holiday ->> 'localName')                   as local_name,
    bool_or(cast(holiday ->> 'global' as boolean)) as is_national,
    min(list_year)                                 as list_year
from listed
group by all
