-- 14. Best-selling track in each genre, by units sold.
-- Ties: no track sold more than 2 units, so most genres have many tracks in first place.
-- Decision: show one track per genre, the one with the lowest TrackId, so the result is
-- the same on every run. tied_tracks says how many tracks share first place: when it is
-- above 1, the track shown is an example, not a clear winner.
-- Genres with no sales do not appear (Opera).
WITH track_sales AS (
    SELECT t.GenreId, t.TrackId, t.Name AS track, sum(il.Quantity) AS units
    FROM raw.InvoiceLine il
    JOIN raw.Track t ON t.TrackId = il.TrackId
    GROUP BY t.GenreId, t.TrackId, t.Name
),
winners AS (
    SELECT *
    FROM track_sales
    QUALIFY rank() OVER (PARTITION BY GenreId ORDER BY units DESC) = 1
)
SELECT
    g.Name AS genre,
    arg_min(w.track, w.TrackId) AS track,
    max(w.units) AS units,
    count(*) AS tied_tracks
FROM winners w
JOIN raw.Genre g ON g.GenreId = w.GenreId
GROUP BY g.GenreId, g.Name
ORDER BY genre;
