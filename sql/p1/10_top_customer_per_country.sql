-- 10. Top customer by revenue in each country.
-- row_number() returns one customer per country. CustomerId breaks ties, so the
-- result is the same on every run (three customers tie in the United Kingdom).
WITH customer_revenue AS (
    SELECT
        c.CustomerId,
        c.Country,
        c.FirstName || ' ' || c.LastName AS customer,
        sum(i.Total) AS revenue
    FROM raw.Customer c
    JOIN raw.Invoice i ON i.CustomerId = c.CustomerId
    GROUP BY c.CustomerId, c.Country, customer
),
ranked AS (
    SELECT
        *,
        row_number() OVER (
            PARTITION BY Country ORDER BY revenue DESC, CustomerId
        ) AS position
    FROM customer_revenue
)
SELECT Country, customer, revenue
FROM ranked
WHERE position = 1
ORDER BY Country;
