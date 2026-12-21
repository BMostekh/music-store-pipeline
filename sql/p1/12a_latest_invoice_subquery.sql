-- 12a. Latest invoice of each customer, filtering the window function in an outer query.
-- InvoiceId breaks ties when a customer has two invoices on the same date.
WITH numbered AS (
    SELECT
        CustomerId, InvoiceId, InvoiceDate, Total,
        row_number() OVER (
            PARTITION BY CustomerId ORDER BY InvoiceDate DESC, InvoiceId DESC
        ) AS rn
    FROM raw.Invoice
)
SELECT CustomerId, InvoiceId, InvoiceDate, Total
FROM numbered
WHERE rn = 1
ORDER BY CustomerId;
