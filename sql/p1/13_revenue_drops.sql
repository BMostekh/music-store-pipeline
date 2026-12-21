-- 13. Months where revenue fell compared with the month before.
-- LAG reads the previous row, not the previous calendar month. That is safe here
-- because every month from the first to the last has invoices.
WITH monthly AS (
    SELECT date_trunc('month', InvoiceDate)::DATE AS invoice_month, sum(Total) AS revenue
    FROM raw.Invoice
    GROUP BY invoice_month
),
compared AS (
    SELECT *, lag(revenue) OVER (ORDER BY invoice_month) AS previous_revenue
    FROM monthly
)
SELECT invoice_month, revenue, previous_revenue, revenue - previous_revenue AS change
FROM compared
WHERE revenue < previous_revenue
ORDER BY invoice_month;
