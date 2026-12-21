-- 5. Five artists with the highest revenue.
-- Uses line amounts: Invoice.Total covers a whole invoice, which can mix artists.
SELECT ar.Name AS artist, sum(il.UnitPrice * il.Quantity) AS revenue
FROM raw.InvoiceLine il
JOIN raw.Track t ON t.TrackId = il.TrackId
JOIN raw.Album al ON al.AlbumId = t.AlbumId
JOIN raw.Artist ar ON ar.ArtistId = al.ArtistId
GROUP BY ar.ArtistId, ar.Name
ORDER BY revenue DESC, artist
LIMIT 5;
