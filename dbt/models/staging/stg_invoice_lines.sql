select
    InvoiceLineId                     as invoice_line_id,
    InvoiceId                         as invoice_id,
    TrackId                           as track_id,
    cast(UnitPrice as decimal(10, 2)) as unit_price_usd,
    Quantity                          as quantity
from {{ source('raw', 'InvoiceLine') }}
