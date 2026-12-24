-- Simulate a second export from the source system: two customers have changed.
-- Run it, then run dbt build again; the snapshot records the new versions.
--   duckdb data/music.duckdb < scripts/simulate_second_load.sql
--
-- Safe to run twice: the second time nothing changes.
-- Note: scripts/load_chinook.sql reloads raw.Customer from the file and undoes this.

-- Customer 1 moves from São José dos Campos, Brazil to Porto, Portugal.
UPDATE raw.Customer
SET Address = 'Rua de Santa Catarina 112', City = 'Porto', State = NULL,
    Country = 'Portugal', PostalCode = '4000-442'
WHERE CustomerId = 1;

-- Customer 2 gets a new email address.
UPDATE raw.Customer
SET Email = 'leonie.kohler@example.com'
WHERE CustomerId = 2;
