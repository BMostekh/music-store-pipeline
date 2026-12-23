-- One row per ECB business day.
--
-- This is the only staging model that removes rows. When a month starts on a day
-- without a rate, the API also returns the last rate before it, so 24 dates are in
-- two monthly files with the same rate (1,327 raw rows, 1,303 dates). Raw keeps them;
-- here we keep the copy from the file of the date's own month (the earlier file name).
-- unique and not_null tests on rate_date guard this.
select
    cast(date as date)            as rate_date,
    base                          as base_currency,
    quote                         as quote_currency,
    cast(rate as decimal(10, 4))  as usd_per_eur
from {{ source('raw', 'rates') }}
qualify row_number() over (partition by date order by _file_name) = 1
