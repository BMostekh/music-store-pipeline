-- 11. Revenue per month with a running total.
WITH monthly AS (
    SELECT date_trunc('month', InvoiceDate)::DATE AS invoice_month, sum(Total) AS revenue
    FROM raw.Invoice
    GROUP BY invoice_month
)
SELECT
    invoice_month,
    revenue,
    sum(revenue) OVER (ORDER BY invoice_month) AS running_total
FROM monthly
ORDER BY invoice_month;
