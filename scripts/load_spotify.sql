-- Load the Spotify Tracks Dataset into raw.spotify_tracks, unchanged. Safe to run again.
-- Download it first (see docs/sources/spotify.md), then run from the repository root:
--   duckdb -bail data/music.duckdb < scripts/load_spotify.sql
--
-- Licence: use for learning only. The rows stay in data/ and in the local database;
-- never commit or publish them.
--
-- Every column is read as text, so nothing is converted or lost on the way in:
-- typing is staging's job. The unnamed first column (a row number) is kept as column00.

SET VARIABLE source = 'spotify-tracks-dataset (Hugging Face, maharshipandya)';
SET VARIABLE file_name = 'dataset.csv';
SET VARIABLE file_hash = (SELECT sha256(content) FROM read_blob('data/spotify/dataset.csv'));
SET VARIABLE run_id = uuid()::VARCHAR;
SET VARIABLE loaded_at = now();

CREATE SCHEMA IF NOT EXISTS raw;

-- Same definition as in scripts/load_chinook.sql and scripts/load_rates.py.
CREATE TABLE IF NOT EXISTS raw.load_manifest (
    run_id     VARCHAR,
    table_name VARCHAR,
    file_name  VARCHAR,
    file_hash  VARCHAR,
    row_count  INTEGER,
    status     VARCHAR,
    message    VARCHAR,
    loaded_at  TIMESTAMPTZ
);

BEGIN TRANSACTION;

CREATE OR REPLACE TABLE raw.spotify_tracks AS
SELECT
    *,
    getvariable('source')    AS _source,
    getvariable('loaded_at') AS _loaded_at,
    getvariable('file_name') AS _file_name,
    getvariable('file_hash') AS _file_hash,
    getvariable('run_id')    AS _run_id
FROM read_csv('data/spotify/dataset.csv', header = true, all_varchar = true);

INSERT INTO raw.load_manifest
SELECT getvariable('run_id'), 'raw.spotify_tracks', getvariable('file_name'),
       getvariable('file_hash'), count(*), 'loaded', NULL, getvariable('loaded_at')
FROM raw.spotify_tracks;

COMMIT;
