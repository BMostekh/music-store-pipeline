-- 7. How many tracks were never sold?
SELECT count(*) AS unsold_tracks
FROM Track t
WHERE NOT EXISTS (SELECT 1 FROM InvoiceLine il WHERE il.TrackId = t.TrackId);
