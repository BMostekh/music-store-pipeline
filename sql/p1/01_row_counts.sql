-- 1. How many rows does each table have?
SELECT 'Album' AS table_name, count(*) AS row_count FROM raw.Album
UNION ALL SELECT 'Artist', count(*) FROM raw.Artist
UNION ALL SELECT 'Customer', count(*) FROM raw.Customer
UNION ALL SELECT 'Employee', count(*) FROM raw.Employee
UNION ALL SELECT 'Genre', count(*) FROM raw.Genre
UNION ALL SELECT 'Invoice', count(*) FROM raw.Invoice
UNION ALL SELECT 'InvoiceLine', count(*) FROM raw.InvoiceLine
UNION ALL SELECT 'MediaType', count(*) FROM raw.MediaType
UNION ALL SELECT 'Track', count(*) FROM raw.Track
ORDER BY table_name;
