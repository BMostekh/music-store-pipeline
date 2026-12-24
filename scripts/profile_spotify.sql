-- Profile raw.spotify_tracks, as in P1 step 3. Reports only; it changes nothing.
--   duckdb -readonly data/music.duckdb < scripts/profile_spotify.sql

-- 1. Size: rows, distinct track IDs, genres.
SELECT count(*) AS row_count,
       count(DISTINCT track_id) AS distinct_track_ids,
       count(DISTINCT track_genre) AS genres
FROM raw.spotify_tracks;

-- 2. Missing values in the columns we will match on.
SELECT count(*) FILTER (WHERE track_id IS NULL)   AS null_track_id,
       count(*) FILTER (WHERE artists IS NULL)    AS null_artists,
       count(*) FILTER (WHERE track_name IS NULL) AS null_track_name
FROM raw.spotify_tracks;

-- 3. Why track_id is not unique: one track is listed once per genre it was found under.
SELECT n_rows_per_track, count(*) AS tracks
FROM (SELECT track_id, count(*) AS n_rows_per_track FROM raw.spotify_tracks GROUP BY track_id)
GROUP BY n_rows_per_track
ORDER BY n_rows_per_track
LIMIT 6;

-- 4. Several artists in one field, separated by ";".
SELECT count(*) FILTER (WHERE artists LIKE '%;%') AS rows_with_several_artists,
       count(DISTINCT artists) AS distinct_artist_fields
FROM raw.spotify_tracks;

-- 5. Distinct single artist names after splitting on ";".
SELECT count(DISTINCT trim(a)) AS distinct_artists
FROM (SELECT unnest(string_split(artists, ';')) AS a FROM raw.spotify_tracks WHERE artists IS NOT NULL);

-- 6. Values that should be numbers but are not.
SELECT count(*) FILTER (WHERE try_cast(popularity AS INTEGER) IS NULL)  AS bad_popularity,
       count(*) FILTER (WHERE try_cast(duration_ms AS INTEGER) IS NULL) AS bad_duration,
       count(*) FILTER (WHERE explicit NOT IN ('True', 'False'))         AS bad_explicit
FROM raw.spotify_tracks;

-- 7. How many of the 275 Chinook artists have the exact same name (case ignored) in Spotify.
SELECT count(*) AS chinook_artists,
       count(*) FILTER (WHERE lower(a.Name) IN (
           SELECT lower(trim(x)) FROM (SELECT unnest(string_split(artists, ';')) AS x FROM raw.spotify_tracks)
       )) AS exact_name_in_spotify
FROM raw.Artist AS a;
