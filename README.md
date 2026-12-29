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

6. Load the two extra artist sources (see `docs/sources/`). Spotify is for learning only:
   its rows stay in `data/` and are never committed. MusicBrainz needs a contact URL in the
   User-Agent: use your repository URL, never an email. The lookup resumes where it stopped, and
   MusicBrainz is often busy (503), so it can take from 5 minutes to over an hour; rerun it until it
   reports 0 looked up.

   ```
   mkdir -p data/spotify
   curl -L -o data/spotify/dataset.csv https://huggingface.co/datasets/maharshipandya/spotify-tracks-dataset/resolve/main/dataset.csv
   duckdb -bail data/music.duckdb < scripts/load_spotify.sql
   .venv/bin/python scripts/lookup_musicbrainz.py --contact https://github.com/<you>/music-store-pipeline
   duckdb -bail data/music.duckdb < scripts/load_musicbrainz.sql
   ```

7. Download the public holidays (Nager.Date, 138 small requests, about a minute) and load them.
   Safe to rerun: each file is replaced.

   ```
   .venv/bin/python scripts/ingest_holidays.py 2008 2013
   duckdb -bail data/music.duckdb < scripts/load_holidays.sql
   ```

8. Build the star schema with dbt (models, snapshots, seeds and tests in one command):

   ```
   cd dbt
   ../.venv/bin/dbt deps --profiles-dir .
   ../.venv/bin/dbt build --profiles-dir .
   ```

   Expect ERROR=0. `fct_invoice` has 412 rows, $2,328.60 and €1,733.53.
   To see the customer history work, run `duckdb data/music.duckdb < scripts/simulate_second_load.sql`
   from the repository root, then `dbt build` again: `dim_customer` goes from 59 to 61 rows.
   Three warnings are expected (`docs/quality.md`): 1 Spotify row in quarantine, 157 tracks with
   tempo 0, 978 tracks without a composer. Every check result is stored in
   `analytics_audit.check_results`.

9. Optional, P4: run the same project on Databricks (Free Edition). Setup once with
   `bash scripts/databricks_setup.sh`, then load and build as described in
   [docs/databricks.md](docs/databricks.md). `bash scripts/compare_targets.sh` checks that both
   engines give the same numbers.

## Contents

- `scripts/`: loading (`load_chinook.sql`, `ingest_rates.py`, `load_rates.py`), the API contract
  (`rates_contract.py`) and the raw-layer profile (`profile_raw.sql`)
- `sql/p1/`: the project 1 queries
- `scripts/ingest_holidays.py`, `scripts/load_holidays.sql`: public holidays (Nager.Date)
- `dbt/`: the star schema (project 3), the genre taxonomy, the artist matching, model-ready
  Gold (`models/marts/model_ready/`), contracts and quality checks;
  `sql/p3/`: P1 questions 4 to 6 rerun on it
- `tests/`: pytest tests and saved API responses in `tests/fixtures/`
- `practice/`: small practice tables for the SQL exercises
- `scripts/databricks_*`, `scripts/export_raw_csv.sh`, `scripts/compare_targets.*`: the Databricks run (P4)
- `notes/answers.md`: query results and answers

## Documentation

- [CLAUDE.md](CLAUDE.md): the key rules, on one page
- [docs/source-model.md](docs/source-model.md): the source tables and how they relate
- [docs/sources/](docs/sources/): one page per source ([Chinook](docs/sources/chinook.md), [Frankfurter](docs/sources/frankfurter.md), [Spotify](docs/sources/spotify.md), [MusicBrainz](docs/sources/musicbrainz.md), [Nager.Date](docs/sources/nager-date.md))
- [docs/design.md](docs/design.md): the star schema, its grain and what it cannot answer
- [docs/entity-resolution.md](docs/entity-resolution.md), [docs/ontology.md](docs/ontology.md): artist matching; relationships and their rules
- [docs/metrics.md](docs/metrics.md): metric definitions, including the euro rule
- [docs/contracts.md](docs/contracts.md): data contracts, versions and the change policy
- [docs/quality.md](docs/quality.md): checks, severities (block, quarantine, warn) and the results table
- [docs/consolidation.md](docs/consolidation.md): bringing two lakes into one lakehouse, and the platform choice
- [docs/databricks.md](docs/databricks.md): running on Databricks (P4): layout, rights, the load, dialect differences, results
- [docs/glossary.md](docs/glossary.md), [docs/naming.md](docs/naming.md)
- [docs/decisions.md](docs/decisions.md): decisions and what they cost
- [docs/limitations.md](docs/limitations.md): what the pipeline does not handle yet
