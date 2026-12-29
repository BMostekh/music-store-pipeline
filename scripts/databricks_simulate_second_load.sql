-- P4 step 9: the second load of scripts/simulate_second_load.sql, on Databricks.
-- Two customers have changed in the source; after this, dbt build --target databricks records
-- the new versions in the snapshot (59 + 2 = 61 customer versions).
-- Run from the repository root, as yourself:
--   .venv/bin/python scripts/databricks_sql.py scripts/databricks_simulate_second_load.sql
-- Safe to run twice: the second time nothing changes.

-- Customer 1 moves from São José dos Campos, Brazil to Porto, Portugal.
UPDATE ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Customer
SET Address = 'Rua de Santa Catarina 112', City = 'Porto', State = NULL,
    Country = 'Portugal', PostalCode = '4000-442'
WHERE CustomerId = 1;

-- Customer 2 gets a new email address.
UPDATE ${MUSIC_RAW_CATALOG}.${MUSIC_RAW_SCHEMA}.Customer
SET Email = 'leonie.kohler@example.com'
WHERE CustomerId = 2;
