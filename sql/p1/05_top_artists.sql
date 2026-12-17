-- 5. Five artists with the highest revenue.
-- Uses line amounts: Invoice.Total covers a whole invoice, which can mix artists.
SELECT ar.Name AS artist, sum(il.UnitPrice * il.Quantity) AS revenue
FROM InvoiceLine il
JOIN Track t ON t.TrackId = il.TrackId
JOIN Album al ON al.AlbumId = t.AlbumId
JOIN Artist ar ON ar.ArtistId = al.ArtistId
GROUP BY ar.ArtistId, ar.Name
ORDER BY revenue DESC, artist
LIMIT 5;
