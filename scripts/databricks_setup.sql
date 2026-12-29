-- P4 step 2: everything the music store needs on Databricks, from an empty workspace.
-- Safe to run twice: every object uses IF NOT EXISTS, and a GRANT that exists changes nothing.
-- Run it through scripts/databricks_setup.sh, as yourself (a workspace admin): that script
-- creates the service principal first and fills in ${TRANSFORMER_APP_ID}.
--
-- Free Edition creates catalogs only in the UI, so everything lives in the existing catalog
-- `workspace`: raw data in schema music_raw, and dbt's schemas music_staging, music_marts, ...

-- Raw: the landing volume for the CSV files, and the schema COPY INTO loads into.
CREATE SCHEMA IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}
    COMMENT 'P4: raw tables of music-store-pipeline, loaded with COPY INTO, never changed by dbt';
CREATE VOLUME IF NOT EXISTS ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.landing
    COMMENT 'P4: CSV files exported from DuckDB, before COPY INTO';

-- Analytics: the schemas dbt builds into (target schema music plus each model folder's +schema).
-- Created here, not by dbt, so the transformer needs no right to create schemas in the catalog.
CREATE SCHEMA IF NOT EXISTS ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_staging;
CREATE SCHEMA IF NOT EXISTS ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_intermediate;
CREATE SCHEMA IF NOT EXISTS ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_marts;
CREATE SCHEMA IF NOT EXISTS ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_seeds;
CREATE SCHEMA IF NOT EXISTS ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_snapshots;
CREATE SCHEMA IF NOT EXISTS ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_audit;

-- The transformer (dbt): read raw, build in the analytics schemas. Nothing else: it cannot
-- change raw tables or files, create schemas, or grant rights to anyone.
GRANT USE CATALOG ON CATALOG ${MUSIC_RAW_CATALOG} TO `${TRANSFORMER_APP_ID}`;
GRANT USE SCHEMA, SELECT ON SCHEMA ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA} TO `${TRANSFORMER_APP_ID}`;
GRANT USE SCHEMA, CREATE TABLE ON SCHEMA ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_staging TO `${TRANSFORMER_APP_ID}`;
GRANT USE SCHEMA, CREATE TABLE ON SCHEMA ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_intermediate TO `${TRANSFORMER_APP_ID}`;
GRANT USE SCHEMA, CREATE TABLE ON SCHEMA ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_marts TO `${TRANSFORMER_APP_ID}`;
GRANT USE SCHEMA, CREATE TABLE ON SCHEMA ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_seeds TO `${TRANSFORMER_APP_ID}`;
GRANT USE SCHEMA, CREATE TABLE ON SCHEMA ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_snapshots TO `${TRANSFORMER_APP_ID}`;
GRANT USE SCHEMA, CREATE TABLE ON SCHEMA ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_audit TO `${TRANSFORMER_APP_ID}`;

-- Proof: what the transformer may do on raw and on the marts schema.
SHOW GRANTS `${TRANSFORMER_APP_ID}` ON SCHEMA ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA};
SHOW GRANTS `${TRANSFORMER_APP_ID}` ON SCHEMA ${MUSIC_ANALYTICS_CATALOG}.${MUSIC_ANALYTICS_SCHEMA}_marts;
