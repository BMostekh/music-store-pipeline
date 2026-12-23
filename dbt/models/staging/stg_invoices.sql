select
    InvoiceId                        as invoice_id,
    CustomerId                       as customer_id,
    cast(InvoiceDate as date)        as invoice_date,
    BillingCity                      as billing_city,
    BillingState                     as billing_state,
    BillingCountry                   as billing_country,
    cast(Total as decimal(10, 2))    as total_usd
from {{ source('raw', 'Invoice') }}
