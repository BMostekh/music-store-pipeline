-- Load the saved MusicBrainz search responses into raw.musicbrainz_artist_search. Safe to run again.
-- Run scripts/lookup_musicbrainz.py first, then from the repository root:
--   duckdb -bail data/music.duckdb < scripts/load_musicbrainz.sql
--
-- One row per Chinook artist looked up: the response body unchanged, as JSON.
-- chinook_artist_id comes from the file name (artist_<ArtistId>.json).

SET VARIABLE source = 'musicbrainz-ws2-artist-search';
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

CREATE OR REPLACE TABLE raw.musicbrainz_artist_search AS
SELECT
    regexp_extract(filename, 'artist_(\d+)\.json$', 1)::INTEGER AS chinook_artist_id,
    content::JSON                                                AS response,
    getvariable('source')                                        AS _source,
    getvariable('loaded_at')                                     AS _loaded_at,
    regexp_extract(filename, '[^/]+$')                           AS _file_name,
    sha256(content)                                              AS _file_hash,
    getvariable('run_id')                                        AS _run_id
FROM read_text('data/raw/musicbrainz/artist_*.json');

INSERT INTO raw.load_manifest
SELECT getvariable('run_id'), 'raw.musicbrainz_artist_search', _file_name, _file_hash, 1,
       'loaded', NULL, getvariable('loaded_at')
FROM raw.musicbrainz_artist_search;

COMMIT;
