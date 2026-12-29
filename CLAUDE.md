# music-store-pipeline: rules for anyone working here (people and AI assistants)

## The rules that matter most

1. **Raw data lives in `data/`** (not in Git) and in schema **`raw`** of `data/music.duckdb`.
   - `data/chinook-1.4.5/Chinook_Sqlite.sqlite`: the music store (release 1.4.5 only).
   - `data/raw/rates/YYYY-MM.json`: one Frankfurter API response per month, unchanged.
   - `data/raw/holidays/<year>-<CC>.json`: one Nager.Date response per year and country, unchanged.
2. **Raw stays unchanged.** Never fix, filter or deduplicate in `raw`. Corrections happen in
   later layers, in one place, with a test. Raw only gains technical columns (`_source`,
   `_loaded_at`, `_file_name`, `_file_hash`, `_run_id`).
3. **Three numbers must not move.** If a change moves one, it is a bug until proven otherwise:
   - total revenue **$2,328.60**
   - **412** invoices
   - **1,327** rows in `raw.rates` (61 files, 1,303 distinct dates)
4. **Everything reruns safely.** Loads replace, never append (except the `raw.load_manifest` log).
   No `datetime.now()` to decide what to load: periods come from arguments.
5. **Tests never call the real API.** Use `tests/fixtures/`.

## How to run

```
duckdb -bail data/music.duckdb < scripts/load_chinook.sql    # Chinook into raw
.venv/bin/python scripts/ingest_rates.py 2008-12 2013-12    # API -> data/raw/rates (~1-8 min)
.venv/bin/python scripts/load_rates.py                       # files -> raw.rates
.venv/bin/python scripts/ingest_holidays.py 2008 2013      # API -> data/raw/holidays (~1 min)
duckdb -bail data/music.duckdb < scripts/load_holidays.sql  # files -> raw.public_holidays
.venv/bin/python -m pytest -q                                # tests
duckdb data/music.duckdb < scripts/profile_raw.sql          # checks on raw
```

## Where to find the rest

- Words and their meaning: `docs/glossary.md`
- Each source (owner, format, grain, keys, known problems): `docs/sources/`
- Naming rules: `docs/naming.md`
- Metric definitions (revenue, euro rule): `docs/metrics.md`
- Contracts and versions: `docs/contracts.md`; checks and severities: `docs/quality.md`
- Why things are the way they are: `docs/decisions.md`
- What it does not handle yet: `docs/limitations.md`
- Running on Databricks (P4): `docs/databricks.md`. Secrets only in `.env`; never print them.
  dbt there runs as the service principal `music-transformer`, with `--selector portable`
- Tables and relationships: `docs/source-model.md`
