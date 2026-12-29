-- P4 step 5: create the ten raw tables and load the CSV files from the landing volume.
-- Run from the repository root, as yourself, after scripts/export_raw_csv.sh:
--   .venv/bin/python scripts/databricks_sql.py scripts/databricks_load.sql --upload data/export
--
-- Safe to rerun: CREATE TABLE IF NOT EXISTS, and COPY INTO remembers which files it has loaded,
-- so a second run loads 0 rows. To load the same files again on purpose, add
-- COPY_OPTIONS ('force' = 'true'), after emptying the table, or every row is there twice.
--
-- Every COPY INTO stops at the first bad row:
--   mode FAILFAST     a row that does not parse fails the statement (the default, PERMISSIVE,
--                     would load it with NULLs and say nothing)
--   escape '"'        DuckDB writes a quote inside a value as "", Spark expects \" by default;
--                     without this, a track name with a quote shifts every column after it
--   AS name           COPY INTO matches columns by NAME, not position: every expression
--                     needs the name of its target column
--   cast(...)         ANSI mode (on in SQL warehouses) makes a value that does not fit the type
--                     an error, not a NULL
-- Technical columns, as on DuckDB: _source, _loaded_at, _file_name (the file in the volume),
-- _run_id. _file_hash is not set: the volume does not give one. For rates, _file_name is the
-- original monthly file from the export (source_file), because stg_rates orders by it.

CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Album (
    AlbumId BIGINT, Title STRING, ArtistId BIGINT,
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);
CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Artist (
    ArtistId BIGINT, Name STRING,
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);
CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Customer (
    CustomerId BIGINT, FirstName STRING, LastName STRING, Company STRING, Address STRING,
    City STRING, State STRING, Country STRING, PostalCode STRING, Phone STRING, Fax STRING,
    Email STRING, SupportRepId BIGINT,
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);
CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Employee (
    EmployeeId BIGINT, LastName STRING, FirstName STRING, Title STRING, ReportsTo BIGINT,
    BirthDate TIMESTAMP, HireDate TIMESTAMP, Address STRING, City STRING, State STRING,
    Country STRING, PostalCode STRING, Phone STRING, Fax STRING, Email STRING,
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);
CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Genre (
    GenreId BIGINT, Name STRING,
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);
CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Invoice (
    InvoiceId BIGINT, CustomerId BIGINT, InvoiceDate TIMESTAMP, BillingAddress STRING,
    BillingCity STRING, BillingState STRING, BillingCountry STRING, BillingPostalCode STRING,
    Total DECIMAL(10,2),
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);
CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.InvoiceLine (
    InvoiceLineId BIGINT, InvoiceId BIGINT, TrackId BIGINT, UnitPrice DECIMAL(10,2), Quantity BIGINT,
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);
CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.MediaType (
    MediaTypeId BIGINT, Name STRING,
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);
CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Track (
    TrackId BIGINT, Name STRING, AlbumId BIGINT, MediaTypeId BIGINT, GenreId BIGINT,
    Composer STRING, Milliseconds BIGINT, Bytes BIGINT, UnitPrice DECIMAL(10,2),
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);
CREATE TABLE IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.rates (
    `date` DATE, base STRING, quote STRING, rate DOUBLE,
    _source STRING, _loaded_at TIMESTAMP, _file_name STRING, _run_id STRING);

-- The files in the volume, before loading (the Snowflake LIST @stage).
LIST '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing';

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Album FROM (
    SELECT cast(AlbumId AS BIGINT) AS AlbumId, Title, cast(ArtistId AS BIGINT) AS ArtistId,
           'chinook-1.4.5' AS _source, current_timestamp() AS _loaded_at,
           _metadata.file_name AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/Album.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Artist FROM (
    SELECT cast(ArtistId AS BIGINT) AS ArtistId, Name,
           'chinook-1.4.5' AS _source, current_timestamp() AS _loaded_at,
           _metadata.file_name AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/Artist.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Customer FROM (
    SELECT cast(CustomerId AS BIGINT) AS CustomerId, FirstName, LastName, Company, Address, City, State,
           Country, PostalCode, Phone, Fax, Email, cast(SupportRepId AS BIGINT) AS SupportRepId,
           'chinook-1.4.5' AS _source, current_timestamp() AS _loaded_at,
           _metadata.file_name AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/Customer.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Employee FROM (
    SELECT cast(EmployeeId AS BIGINT) AS EmployeeId, LastName, FirstName, Title, cast(ReportsTo AS BIGINT) AS ReportsTo,
           cast(BirthDate AS TIMESTAMP) AS BirthDate, cast(HireDate AS TIMESTAMP) AS HireDate, Address, City, State,
           Country, PostalCode, Phone, Fax, Email,
           'chinook-1.4.5' AS _source, current_timestamp() AS _loaded_at,
           _metadata.file_name AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/Employee.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Genre FROM (
    SELECT cast(GenreId AS BIGINT) AS GenreId, Name,
           'chinook-1.4.5' AS _source, current_timestamp() AS _loaded_at,
           _metadata.file_name AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/Genre.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Invoice FROM (
    SELECT cast(InvoiceId AS BIGINT) AS InvoiceId, cast(CustomerId AS BIGINT) AS CustomerId, cast(InvoiceDate AS TIMESTAMP) AS InvoiceDate,
           BillingAddress, BillingCity, BillingState, BillingCountry, BillingPostalCode,
           cast(Total AS DECIMAL(10,2)) AS Total,
           'chinook-1.4.5' AS _source, current_timestamp() AS _loaded_at,
           _metadata.file_name AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/Invoice.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.InvoiceLine FROM (
    SELECT cast(InvoiceLineId AS BIGINT) AS InvoiceLineId, cast(InvoiceId AS BIGINT) AS InvoiceId, cast(TrackId AS BIGINT) AS TrackId,
           cast(UnitPrice AS DECIMAL(10,2)) AS UnitPrice, cast(Quantity AS BIGINT) AS Quantity,
           'chinook-1.4.5' AS _source, current_timestamp() AS _loaded_at,
           _metadata.file_name AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/InvoiceLine.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.MediaType FROM (
    SELECT cast(MediaTypeId AS BIGINT) AS MediaTypeId, Name,
           'chinook-1.4.5' AS _source, current_timestamp() AS _loaded_at,
           _metadata.file_name AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/MediaType.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Track FROM (
    SELECT cast(TrackId AS BIGINT) AS TrackId, Name, cast(AlbumId AS BIGINT) AS AlbumId, cast(MediaTypeId AS BIGINT) AS MediaTypeId,
           cast(GenreId AS BIGINT) AS GenreId, Composer, cast(Milliseconds AS BIGINT) AS Milliseconds, cast(Bytes AS BIGINT) AS Bytes,
           cast(UnitPrice AS DECIMAL(10,2)) AS UnitPrice,
           'chinook-1.4.5' AS _source, current_timestamp() AS _loaded_at,
           _metadata.file_name AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/Track.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');

COPY INTO ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.rates FROM (
    SELECT cast(`date` AS DATE) AS `date`, base, quote, cast(rate AS DOUBLE) AS rate,
           'frankfurter-v2/ecb' AS _source, current_timestamp() AS _loaded_at,
           source_file AS _file_name, '${RUN_ID}' AS _run_id
    FROM '/Volumes/${MUSIC_RAW_CATALOG}/${MUSIC_RAW_SCHEMA}/landing/rates.csv')
FILEFORMAT = CSV FORMAT_OPTIONS ('header' = 'true', 'mode' = 'FAILFAST', 'escape' = '"');
