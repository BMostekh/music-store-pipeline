-- Rebuild the raw layer of data/music.duckdb from the Chinook SQLite file. Safe to run again.
-- Copies the 9 tables the questions use into schema raw. Playlist and PlaylistTrack are left out.
-- Run from the repository root:
--   duckdb -bail data/music.duckdb < scripts/load_chinook.sql
--
-- Each row also gets technical columns that say where it came from:
-- _source, _loaded_at, _file_name, _file_hash, _run_id. They describe the load,
-- not the data, so the source columns stay exactly as they arrived.
-- raw.load_manifest gets one row per table per run.

INSTALL sqlite;
LOAD sqlite;
ATTACH 'data/chinook-1.4.5/Chinook_Sqlite.sqlite'
    AS src (TYPE sqlite, READ_ONLY);

SET VARIABLE source = 'chinook-1.4.5';
SET VARIABLE file_name = 'Chinook_Sqlite.sqlite';
SET VARIABLE file_hash = (
    SELECT sha256(content) FROM read_blob('data/chinook-1.4.5/Chinook_Sqlite.sqlite')
);
SET VARIABLE run_id = uuid()::VARCHAR;
SET VARIABLE loaded_at = now();

CREATE SCHEMA IF NOT EXISTS raw;

-- Same definition as in scripts/load_rates.py.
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

-- The technical columns, added to every table below.
CREATE OR REPLACE MACRO tech() AS TABLE
    SELECT
        getvariable('source')    AS _source,
        getvariable('loaded_at') AS _loaded_at,
        getvariable('file_name') AS _file_name,
        getvariable('file_hash') AS _file_hash,
        getvariable('run_id')    AS _run_id;

BEGIN TRANSACTION;

CREATE OR REPLACE TABLE raw.Album AS SELECT * FROM src.Album, tech();
CREATE OR REPLACE TABLE raw.Artist AS SELECT * FROM src.Artist, tech();
CREATE OR REPLACE TABLE raw.Customer AS SELECT * FROM src.Customer, tech();
CREATE OR REPLACE TABLE raw.Employee AS SELECT * FROM src.Employee, tech();
CREATE OR REPLACE TABLE raw.Genre AS SELECT * FROM src.Genre, tech();
CREATE OR REPLACE TABLE raw.MediaType AS SELECT * FROM src.MediaType, tech();

-- Money arrives from SQLite as DOUBLE. Convert it to exact decimals.
CREATE OR REPLACE TABLE raw.Invoice AS
SELECT * REPLACE (Total::DECIMAL(10, 2) AS Total) FROM src.Invoice, tech();

CREATE OR REPLACE TABLE raw.InvoiceLine AS
SELECT * REPLACE (UnitPrice::DECIMAL(10, 2) AS UnitPrice) FROM src.InvoiceLine, tech();

CREATE OR REPLACE TABLE raw.Track AS
SELECT * REPLACE (UnitPrice::DECIMAL(10, 2) AS UnitPrice) FROM src.Track, tech();

INSERT INTO raw.load_manifest
SELECT
    getvariable('run_id'), 'raw.' || t.name, getvariable('file_name'), getvariable('file_hash'),
    t.row_count, 'loaded', NULL, getvariable('loaded_at')
FROM (VALUES
    ('Album',       (SELECT count(*) FROM raw.Album)),
    ('Artist',      (SELECT count(*) FROM raw.Artist)),
    ('Customer',    (SELECT count(*) FROM raw.Customer)),
    ('Employee',    (SELECT count(*) FROM raw.Employee)),
    ('Genre',       (SELECT count(*) FROM raw.Genre)),
    ('Invoice',     (SELECT count(*) FROM raw.Invoice)),
    ('InvoiceLine', (SELECT count(*) FROM raw.InvoiceLine)),
    ('MediaType',   (SELECT count(*) FROM raw.MediaType)),
    ('Track',       (SELECT count(*) FROM raw.Track))
) AS t(name, row_count);

COMMIT;

DROP MACRO tech;
DETACH src;
