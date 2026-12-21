-- 9. Every employee with their manager's name.
-- LEFT JOIN keeps the employee who has no manager.
SELECT
    e.FirstName || ' ' || e.LastName AS employee,
    e.Title AS title,
    m.FirstName || ' ' || m.LastName AS manager
FROM raw.Employee e
LEFT JOIN raw.Employee m ON m.EmployeeId = e.ReportsTo
ORDER BY e.EmployeeId;
