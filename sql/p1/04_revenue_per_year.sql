-- 4. Revenue per year.
SELECT year(InvoiceDate) AS invoice_year, sum(Total) AS revenue
FROM raw.Invoice
GROUP BY invoice_year
ORDER BY invoice_year;
