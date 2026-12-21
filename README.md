# music-store-pipeline

Loads the [Chinook](https://github.com/lerocha/chinook-database) music store database into DuckDB
and answers questions about it in SQL.

## Setup

You need the [DuckDB CLI](https://duckdb.org/docs/installation/). Run everything from the
repository root.

1. Download the Chinook source into `data/`, which is not in the repository:

   ```
   mkdir -p data
   curl -L -o data/chinook.zip https://github.com/lerocha/chinook-database/archive/refs/heads/master.zip
   unzip -q data/chinook.zip -d data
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
