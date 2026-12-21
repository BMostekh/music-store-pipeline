-- 3. Total revenue, number of invoices, average invoice value.
SELECT
    sum(Total) AS total_revenue,
    count(*) AS invoices,
    round(avg(Total), 2) AS avg_invoice
FROM raw.Invoice;
