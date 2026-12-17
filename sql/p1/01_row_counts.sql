-- 1. How many rows does each table have?
SELECT 'Album' AS table_name, count(*) AS row_count FROM Album
UNION ALL SELECT 'Artist', count(*) FROM Artist
UNION ALL SELECT 'Customer', count(*) FROM Customer
UNION ALL SELECT 'Employee', count(*) FROM Employee
UNION ALL SELECT 'Genre', count(*) FROM Genre
UNION ALL SELECT 'Invoice', count(*) FROM Invoice
UNION ALL SELECT 'InvoiceLine', count(*) FROM InvoiceLine
UNION ALL SELECT 'MediaType', count(*) FROM MediaType
UNION ALL SELECT 'Playlist', count(*) FROM Playlist
UNION ALL SELECT 'PlaylistTrack', count(*) FROM PlaylistTrack
UNION ALL SELECT 'Track', count(*) FROM Track
ORDER BY table_name;
