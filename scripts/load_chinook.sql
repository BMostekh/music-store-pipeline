-- Rebuild the raw layer of data/music.duckdb from the Chinook SQLite file. Safe to run again.
-- Copies the 9 tables the questions use into schema raw. Playlist and PlaylistTrack are left out.
-- Run from the repository root:
--   duckdb -bail data/music.duckdb < scripts/load_chinook.sql

INSTALL sqlite;
LOAD sqlite;
ATTACH 'data/chinook-database-master/ChinookDatabase/DataSources/Chinook_Sqlite.sqlite'
    AS src (TYPE sqlite, READ_ONLY);

CREATE SCHEMA IF NOT EXISTS raw;

CREATE OR REPLACE TABLE raw.Album AS SELECT * FROM src.Album;
CREATE OR REPLACE TABLE raw.Artist AS SELECT * FROM src.Artist;
CREATE OR REPLACE TABLE raw.Customer AS SELECT * FROM src.Customer;
CREATE OR REPLACE TABLE raw.Employee AS SELECT * FROM src.Employee;
CREATE OR REPLACE TABLE raw.Genre AS SELECT * FROM src.Genre;
CREATE OR REPLACE TABLE raw.MediaType AS SELECT * FROM src.MediaType;

-- Money arrives from SQLite as DOUBLE. Convert it to exact decimals.
CREATE OR REPLACE TABLE raw.Invoice AS
SELECT * REPLACE (Total::DECIMAL(10, 2) AS Total) FROM src.Invoice;

CREATE OR REPLACE TABLE raw.InvoiceLine AS
SELECT * REPLACE (UnitPrice::DECIMAL(10, 2) AS UnitPrice) FROM src.InvoiceLine;

CREATE OR REPLACE TABLE raw.Track AS
SELECT * REPLACE (UnitPrice::DECIMAL(10, 2) AS UnitPrice) FROM src.Track;

DETACH src;
