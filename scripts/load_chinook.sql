-- Rebuild data/music.duckdb from the Chinook SQLite file. Safe to run again.
-- Run from the repository root:
--   duckdb -bail data/music.duckdb < scripts/load_chinook.sql

INSTALL sqlite;
LOAD sqlite;
ATTACH 'data/chinook-database-master/ChinookDatabase/DataSources/Chinook_Sqlite.sqlite'
    AS src (TYPE sqlite, READ_ONLY);

CREATE OR REPLACE TABLE Album AS SELECT * FROM src.Album;
CREATE OR REPLACE TABLE Artist AS SELECT * FROM src.Artist;
CREATE OR REPLACE TABLE Customer AS SELECT * FROM src.Customer;
CREATE OR REPLACE TABLE Employee AS SELECT * FROM src.Employee;
CREATE OR REPLACE TABLE Genre AS SELECT * FROM src.Genre;
CREATE OR REPLACE TABLE MediaType AS SELECT * FROM src.MediaType;
CREATE OR REPLACE TABLE Playlist AS SELECT * FROM src.Playlist;
CREATE OR REPLACE TABLE PlaylistTrack AS SELECT * FROM src.PlaylistTrack;

-- Money arrives from SQLite as DOUBLE. Convert it to exact decimals.
CREATE OR REPLACE TABLE Invoice AS
SELECT * REPLACE (Total::DECIMAL(10, 2) AS Total) FROM src.Invoice;

CREATE OR REPLACE TABLE InvoiceLine AS
SELECT * REPLACE (UnitPrice::DECIMAL(10, 2) AS UnitPrice) FROM src.InvoiceLine;

CREATE OR REPLACE TABLE Track AS
SELECT * REPLACE (UnitPrice::DECIMAL(10, 2) AS UnitPrice) FROM src.Track;

DETACH src;
