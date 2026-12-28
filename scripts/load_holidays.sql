-- Load the saved Nager.Date responses into raw.public_holidays. Safe to run again.
-- Run scripts/ingest_holidays.py first, then from the repository root:
--   duckdb -bail data/music.duckdb < scripts/load_holidays.sql
--
-- One row per file (one year for one country): the response body unchanged, as JSON.
-- Year and country come from the file name (<year>-<CC>.json). Flattening and
-- de-duplication happen in dbt (stg_public_holidays), not here.

SET VARIABLE source = 'nager-date-v3-public-holidays';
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

CREATE OR REPLACE TABLE raw.public_holidays AS
SELECT
    regexp_extract(filename, '(\d{4})-([A-Z]{2})\.json$', 1)::INTEGER AS list_year,
    regexp_extract(filename, '(\d{4})-([A-Z]{2})\.json$', 2)          AS country_code,
    content::JSON                                                      AS response,
    getvariable('source')                                              AS _source,
    getvariable('loaded_at')                                           AS _loaded_at,
    regexp_extract(filename, '[^/]+$')                                 AS _file_name,
    sha256(content)                                                    AS _file_hash,
    getvariable('run_id')                                              AS _run_id
FROM read_text('data/raw/holidays/*.json');

INSERT INTO raw.load_manifest
SELECT getvariable('run_id'), 'raw.public_holidays', _file_name, _file_hash,
       json_array_length(response)::INTEGER, 'loaded', NULL, getvariable('loaded_at')
FROM raw.public_holidays;

COMMIT;
