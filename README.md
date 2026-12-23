# music-store-pipeline

Loads the [Chinook](https://github.com/lerocha/chinook-database) music store database and daily
EUR->USD exchange rates from the [Frankfurter API](https://frankfurter.dev) into DuckDB, and
answers questions about them in SQL.

## Setup

You need the [DuckDB CLI](https://duckdb.org/docs/installation/), Python 3.12 and
[uv](https://docs.astral.sh/uv/). Run everything from the repository root.

1. Create the Python environment:

   ```
   uv venv --python 3.12 .venv
   uv pip install --python .venv/bin/python -r requirements.txt
   ```

2. Download Chinook release 1.4.5 into `data/`, which is not in the repository. Use this release:
   newer ones date the invoices 2021 to 2025, which do not match the 2008 to 2013 exchange rates.

   ```
   mkdir -p data/chinook-1.4.5
   curl -L -o data/chinook-1.4.5/Chinook_Sqlite.sqlite https://github.com/lerocha/chinook-database/releases/download/v1.4.5/Chinook_Sqlite.sqlite
   ```

3. Build the Chinook raw layer in `data/music.duckdb`. You can run this again at any time:

   ```
   duckdb -bail data/music.duckdb < scripts/load_chinook.sql
   ```

4. Download the exchange rates, one file per month, then load them into `raw.rates`.
   The download takes 1 to 8 minutes, depending on the API's rate limit. Both steps are safe to rerun.

   ```
   .venv/bin/python scripts/ingest_rates.py 2008-12 2013-12
   .venv/bin/python scripts/load_rates.py
   ```

   Expect 61 files and 1,327 rows in `raw.rates` (1,303 distinct dates).

5. Check it:

   ```
   .venv/bin/python -m pytest -q                         # tests, no network
   duckdb data/music.duckdb < scripts/profile_raw.sql   # checks on the raw layer
   duckdb data/music.duckdb < sql/p1/03_revenue_summary.sql
   ```

   The last one should show a total revenue of 2328.60 from 412 invoices.

6. Build the star schema with dbt (models, snapshot and tests in one command):

   ```
   cd dbt
   ../.venv/bin/dbt deps --profiles-dir .
   ../.venv/bin/dbt build --profiles-dir .
   ```

   Expect PASS=65 and ERROR=0. `fct_invoice` has 412 rows, $2,328.60 and €1,733.53.
   To see the customer history work, run `duckdb data/music.duckdb < scripts/simulate_second_load.sql`
   from the repository root, then `dbt build` again: `dim_customer` goes from 59 to 61 rows.

## Contents

- `scripts/`: loading (`load_chinook.sql`, `ingest_rates.py`, `load_rates.py`), the API contract
  (`rates_contract.py`) and the raw-layer profile (`profile_raw.sql`)
- `sql/p1/`: the project 1 queries
- `dbt/`: the star schema (project 3); `sql/p3/`: P1 questions 4 to 6 rerun on it
- `tests/`: pytest tests and saved API responses in `tests/fixtures/`
- `practice/`: small practice tables for the SQL exercises
- `notes/answers.md`: query results and answers

## Documentation

- [CLAUDE.md](CLAUDE.md): the key rules, on one page
- [docs/source-model.md](docs/source-model.md): the source tables and how they relate
- [docs/sources/](docs/sources/): one page per source ([Chinook](docs/sources/chinook.md), [Frankfurter](docs/sources/frankfurter.md))
- [docs/design.md](docs/design.md): the star schema, its grain and what it cannot answer
- [docs/metrics.md](docs/metrics.md): metric definitions, including the euro rule
- [docs/glossary.md](docs/glossary.md), [docs/naming.md](docs/naming.md)
- [docs/decisions.md](docs/decisions.md): decisions and what they cost
- [docs/limitations.md](docs/limitations.md): what the pipeline does not handle yet
