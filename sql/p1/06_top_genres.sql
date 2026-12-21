-- 6. Five genres with the highest revenue.
SELECT g.Name AS genre, sum(il.UnitPrice * il.Quantity) AS revenue
FROM raw.InvoiceLine il
JOIN raw.Track t ON t.TrackId = il.TrackId
JOIN raw.Genre g ON g.GenreId = t.GenreId
GROUP BY g.GenreId, g.Name
ORDER BY revenue DESC, genre
LIMIT 5;
