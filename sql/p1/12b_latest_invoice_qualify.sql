-- 12b. The same result with QUALIFY, which filters window functions directly.
SELECT CustomerId, InvoiceId, InvoiceDate, Total
FROM raw.Invoice
QUALIFY row_number() OVER (
    PARTITION BY CustomerId ORDER BY InvoiceDate DESC, InvoiceId DESC
) = 1
ORDER BY CustomerId;
