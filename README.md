# music-store-pipeline

Loads the [Chinook](https://github.com/lerocha/chinook-database) music store database into DuckDB
and answers questions about it in SQL.

## Setup

You need the [DuckDB CLI](https://duckdb.org/docs/installation/). Run everything from the
repository root.

1. Download Chinook release 1.4.5 into `data/`, which is not in the repository. Use this release:
   newer ones date the invoices 2021 to 2025, which do not match the 2008 to 2013 exchange rates.

   ```
   mkdir -p data/chinook-1.4.5
   curl -L -o data/chinook-1.4.5/Chinook_Sqlite.sqlite https://github.com/lerocha/chinook-database/releases/download/v1.4.5/Chinook_Sqlite.sqlite
   ```

2. Build `data/music.duckdb`. You can run this again at any time:

   ```
   duckdb -bail data/music.duckdb < scripts/load_chinook.sql
   ```

3. Run a query:

   ```
   duckdb data/music.duckdb < sql/p1/03_revenue_summary.sql
   ```

   It should show a total revenue of 2328.60 from 412 invoices.

## Contents

- `sql/p1/`: the project 1 queries
- `notes/answers.md`: their results
- `docs/source-model.md`: the source tables and how they relate
