-- 8. Revenue and number of customers per sales support agent.
-- DISTINCT is needed because the invoice join repeats each customer.
SELECT
    e.FirstName || ' ' || e.LastName AS agent,
    count(DISTINCT c.CustomerId) AS customers,
    coalesce(sum(i.Total), 0) AS revenue
FROM raw.Employee e
LEFT JOIN raw.Customer c ON c.SupportRepId = e.EmployeeId
LEFT JOIN raw.Invoice i ON i.CustomerId = c.CustomerId
WHERE e.Title = 'Sales Support Agent'
GROUP BY e.EmployeeId, agent
ORDER BY revenue DESC, agent;
