{{ config(meta={'check_kind': 'completeness'}) }}
-- Every invoice needs an exchange rate. Returns the invoices without one.
select invoice_id, invoice_date
from {{ ref('fct_invoice') }}
where usd_per_eur is null or revenue_eur is null
