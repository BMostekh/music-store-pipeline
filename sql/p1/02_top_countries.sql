-- 2. Which five countries have the most customers?
-- Country breaks ties, so the result is the same on every run.
SELECT Country, count(*) AS customers
FROM raw.Customer
GROUP BY Country
ORDER BY customers DESC, Country
LIMIT 5;
