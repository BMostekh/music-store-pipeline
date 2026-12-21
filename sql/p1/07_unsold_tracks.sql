-- 7. How many tracks were never sold?
SELECT count(*) AS unsold_tracks
FROM raw.Track t
WHERE NOT EXISTS (SELECT 1 FROM raw.InvoiceLine il WHERE il.TrackId = t.TrackId);
