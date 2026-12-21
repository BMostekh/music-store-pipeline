-- Profile the Chinook raw layer: what the source really contains, before anything is built on it.
-- Run from the repository root, after load_chinook.sql:
--   duckdb data/music.duckdb < scripts/profile_raw.sql
-- Every check prints one table. In checks 2, 3, 6 and 7 the good answer is all zeros.

-- 1. Row counts per table.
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

-- 2. Primary keys: a key must be unique and never NULL.
--    DuckDB did not copy the keys from SQLite, so nothing enforces this: we check it.
--    duplicate_keys = rows - distinct keys. Both columns must be 0.
SELECT 'Album.AlbumId' AS primary_key, count(*) - count(DISTINCT AlbumId) AS duplicate_keys, count(*) - count(AlbumId) AS null_keys FROM raw.Album
UNION ALL SELECT 'Artist.ArtistId', count(*) - count(DISTINCT ArtistId), count(*) - count(ArtistId) FROM raw.Artist
UNION ALL SELECT 'Customer.CustomerId', count(*) - count(DISTINCT CustomerId), count(*) - count(CustomerId) FROM raw.Customer
UNION ALL SELECT 'Employee.EmployeeId', count(*) - count(DISTINCT EmployeeId), count(*) - count(EmployeeId) FROM raw.Employee
UNION ALL SELECT 'Genre.GenreId', count(*) - count(DISTINCT GenreId), count(*) - count(GenreId) FROM raw.Genre
UNION ALL SELECT 'Invoice.InvoiceId', count(*) - count(DISTINCT InvoiceId), count(*) - count(InvoiceId) FROM raw.Invoice
UNION ALL SELECT 'InvoiceLine.InvoiceLineId', count(*) - count(DISTINCT InvoiceLineId), count(*) - count(InvoiceLineId) FROM raw.InvoiceLine
UNION ALL SELECT 'MediaType.MediaTypeId', count(*) - count(DISTINCT MediaTypeId), count(*) - count(MediaTypeId) FROM raw.MediaType
UNION ALL SELECT 'Track.TrackId', count(*) - count(DISTINCT TrackId), count(*) - count(TrackId) FROM raw.Track;

-- 3. NULLs in the columns the questions rely on. All must be 0.
SELECT 'Invoice.CustomerId' AS column_name, count(*) FILTER (WHERE CustomerId IS NULL) AS nulls FROM raw.Invoice
UNION ALL SELECT 'Invoice.InvoiceDate', count(*) FILTER (WHERE InvoiceDate IS NULL) FROM raw.Invoice
UNION ALL SELECT 'Invoice.Total', count(*) FILTER (WHERE Total IS NULL) FROM raw.Invoice
UNION ALL SELECT 'InvoiceLine.InvoiceId', count(*) FILTER (WHERE InvoiceId IS NULL) FROM raw.InvoiceLine
UNION ALL SELECT 'InvoiceLine.TrackId', count(*) FILTER (WHERE TrackId IS NULL) FROM raw.InvoiceLine
UNION ALL SELECT 'InvoiceLine.UnitPrice', count(*) FILTER (WHERE UnitPrice IS NULL) FROM raw.InvoiceLine
UNION ALL SELECT 'InvoiceLine.Quantity', count(*) FILTER (WHERE Quantity IS NULL) FROM raw.InvoiceLine
UNION ALL SELECT 'Customer.Country', count(*) FILTER (WHERE Country IS NULL) FROM raw.Customer;

-- 4. NULLs that are allowed: optional fields and optional links. Know them before you join or group on them.
SELECT 'Track.AlbumId' AS column_name, count(*) FILTER (WHERE AlbumId IS NULL) AS nulls, count(*) AS row_count FROM raw.Track
UNION ALL SELECT 'Track.GenreId', count(*) FILTER (WHERE GenreId IS NULL), count(*) FROM raw.Track
UNION ALL SELECT 'Track.Composer', count(*) FILTER (WHERE Composer IS NULL), count(*) FROM raw.Track
UNION ALL SELECT 'Customer.Company', count(*) FILTER (WHERE Company IS NULL), count(*) FROM raw.Customer
UNION ALL SELECT 'Customer.State', count(*) FILTER (WHERE State IS NULL), count(*) FROM raw.Customer
UNION ALL SELECT 'Customer.SupportRepId', count(*) FILTER (WHERE SupportRepId IS NULL), count(*) FROM raw.Customer
UNION ALL SELECT 'Invoice.BillingState', count(*) FILTER (WHERE BillingState IS NULL), count(*) FROM raw.Invoice
UNION ALL SELECT 'Employee.ReportsTo', count(*) FILTER (WHERE ReportsTo IS NULL), count(*) FROM raw.Employee;

-- 5. Ranges: dates and amounts. Look for anything impossible (future dates, negative money).
SELECT 'Invoice.InvoiceDate' AS column_name, min(InvoiceDate)::VARCHAR AS lowest, max(InvoiceDate)::VARCHAR AS highest FROM raw.Invoice
UNION ALL SELECT 'Invoice.Total', min(Total)::VARCHAR, max(Total)::VARCHAR FROM raw.Invoice
UNION ALL SELECT 'InvoiceLine.UnitPrice', min(UnitPrice)::VARCHAR, max(UnitPrice)::VARCHAR FROM raw.InvoiceLine
UNION ALL SELECT 'InvoiceLine.Quantity', min(Quantity)::VARCHAR, max(Quantity)::VARCHAR FROM raw.InvoiceLine
UNION ALL SELECT 'Employee.HireDate', min(HireDate)::VARCHAR, max(HireDate)::VARCHAR FROM raw.Employee;

-- 6. Orphans: a foreign key that points to no row. All must be 0.
--    An orphan silently disappears in an INNER JOIN, so totals come out too low with no error.
SELECT 'InvoiceLine.InvoiceId -> Invoice' AS link, count(*) AS orphans
FROM raw.InvoiceLine c WHERE NOT EXISTS (SELECT 1 FROM raw.Invoice p WHERE p.InvoiceId = c.InvoiceId)
UNION ALL SELECT 'InvoiceLine.TrackId -> Track', count(*)
FROM raw.InvoiceLine c WHERE NOT EXISTS (SELECT 1 FROM raw.Track p WHERE p.TrackId = c.TrackId)
UNION ALL SELECT 'Invoice.CustomerId -> Customer', count(*)
FROM raw.Invoice c WHERE NOT EXISTS (SELECT 1 FROM raw.Customer p WHERE p.CustomerId = c.CustomerId)
UNION ALL SELECT 'Customer.SupportRepId -> Employee', count(*)
FROM raw.Customer c WHERE c.SupportRepId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM raw.Employee p WHERE p.EmployeeId = c.SupportRepId)
UNION ALL SELECT 'Employee.ReportsTo -> Employee', count(*)
FROM raw.Employee c WHERE c.ReportsTo IS NOT NULL AND NOT EXISTS (SELECT 1 FROM raw.Employee p WHERE p.EmployeeId = c.ReportsTo)
UNION ALL SELECT 'Track.AlbumId -> Album', count(*)
FROM raw.Track c WHERE c.AlbumId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM raw.Album p WHERE p.AlbumId = c.AlbumId)
UNION ALL SELECT 'Track.GenreId -> Genre', count(*)
FROM raw.Track c WHERE c.GenreId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM raw.Genre p WHERE p.GenreId = c.GenreId)
UNION ALL SELECT 'Track.MediaTypeId -> MediaType', count(*)
FROM raw.Track c WHERE NOT EXISTS (SELECT 1 FROM raw.MediaType p WHERE p.MediaTypeId = c.MediaTypeId)
UNION ALL SELECT 'Album.ArtistId -> Artist', count(*)
FROM raw.Album c WHERE NOT EXISTS (SELECT 1 FROM raw.Artist p WHERE p.ArtistId = c.ArtistId);

-- 7. The two grains of revenue agree: each invoice's Total equals the sum of its lines.
--    invoices_that_differ must be 0; both totals must be 2,328.60.
WITH lines AS (
    SELECT InvoiceId, sum(UnitPrice * Quantity) AS line_total
    FROM raw.InvoiceLine
    GROUP BY InvoiceId
)
SELECT
    count(*) FILTER (WHERE i.Total <> coalesce(l.line_total, 0)) AS invoices_that_differ,
    sum(i.Total) AS invoice_total,
    sum(l.line_total) AS line_total
FROM raw.Invoice i
LEFT JOIN lines l ON l.InvoiceId = i.InvoiceId;
