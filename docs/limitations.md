# Limitations

What this pipeline does not handle yet, what that means in practice, and when it is planned.
Read this before trusting a number from `raw`. Decisions behind these are in `docs/decisions.md`.

## Data

| Limitation | What it means | Planned |
| --- | --- | --- |
| `raw.rates` is not unique on `date` | 24 dates appear in two monthly files (1,327 rows, 1,303 dates). A join on `date` fans out | Fixed in raw by design; `stg_rates` keeps one row per date, tested `unique` |
| No rate on weekends and holidays | 118 of 412 invoices fall on a weekend. A plain join on the invoice date finds no rate | Handled in `int_invoice_rates` (rate on or before); 122 invoices use an earlier date |
| Rates are stored as `DOUBLE` | Sums show floating-point noise (1733.5299999999995 instead of 1,733.53) | Still `DOUBLE` in raw; staging casts to `DECIMAL(10,4)` and `fct_invoice` rounds per invoice |
| One currency pair, one period | Only EUR->USD from the ECB, December 2008 to December 2013 | Not planned; a second quote is a stretch task |
| Chinook is a fixed snapshot | Release 1.4.5 only. Newer releases date invoices 2021 to 2025 and break the rates join | By design |
| Artist comes from the album | Compilation tracks show the album's artist, not the performer | Not fixable from this source |
| Playlist tables are not loaded | `Playlist` and `PlaylistTrack` are in the source but not in `raw` | Reload if a question needs them |
| No time zones | `InvoiceDate` has no time zone; ECB dates are Central European business days. Both are treated as plain dates | Write the rule down before any timestamp data arrives |

## Ingestion

| Limitation | What it means | Planned |
| --- | --- | --- |
| A run stops at the first month that fails | After 6 tries or 300 s of waiting for one month, the run ends; later months are not attempted. Rerun from that month (seen on 21 Dec 2026, December 2009) | Week 4: the scheduler retries the task |
| No incremental mode | Every run downloads the whole range given; there is no "only new months" option (watermark) | Stretch task (`--since-last`) |
| Run time depends on the API | 1 to 11 minutes for 61 months, depending on how often it rate-limits | None |
| A changed month is replaced silently | If the source changed an old rate, a rerun overwrites the file. `_file_hash` changes, but nothing alerts on it | Week 4: monitoring |
| The contract forbids new fields | An added field in the API response stops the run, like a renamed one. The contract must be updated by hand | By design (`docs/decisions.md`, decision 8) |
| The real API is not tested automatically | Tests use saved responses and a fake session. A change on the API side shows up only in a real run | By design: such a test would be slow and flaky |

## Loading and checks

| Limitation | What it means | Planned |
| --- | --- | --- |
| Loads rebuild whole tables | `load_rates.py` reads every file into memory and replaces `raw.rates`. Fine for 1,327 rows, not for millions | Week 3: bulk and incremental loads |
| Keys are not enforced | DuckDB did not copy the SQLite keys. A duplicate or orphan is caught only when someone runs `profile_raw.sql` | Raw still has none; staging and marts have `unique`, `not_null` and relationship tests |
| `profile_raw.sql` reports, it does not stop anything | A bad count prints a number; nothing fails | The dbt tests now fail the build; `profile_raw.sql` still only reports. Week 4: gates |
| `raw.load_manifest` only grows | One row per table or file per run, never cleaned up | Fine at this size |
| The manifest is defined twice | Its `CREATE TABLE` is in both `load_chinook.sql` and `load_rates.py`; they must be changed together | Week 2: one place, in dbt |

## Running it

| Limitation | What it means | Planned |
| --- | --- | --- |
| Everything runs by hand | No scheduler and no CI: tests, loads and the profile run only when someone starts them | Week 4: Airflow and GitHub Actions |
| Local, single user | One DuckDB file on one laptop. `data/` is not in Git, so the raw files exist only there and at the source | Week 3: cloud warehouse and lakehouse |

## Star schema and artist matching (week 2)

| Limitation | What it means | Plan |
|---|---|---|
| Customer history starts at the first snapshot | `valid_from` is when the snapshot ran, not when the customer really moved. Every 2009 invoice joins to a version that starts in 2026 | Accept: the source has no change dates |
| Changes between snapshots are lost | If a customer moves twice between two runs, only the last address is kept | Run the snapshot on every load (week 4) |
| Joining invoices to `dim_customer` on `customer_id` alone fans out | With history, it gives 426 invoices and $2,405.84 instead of 412 and $2,328.60 | Join on `is_current` or on the date range (`docs/design.md`) |
| Marts are rebuilt in full | Fine at 412 invoices; slow at millions | Incremental models (week 2 stretch) |
| Spotify has no artist IDs | The name is the source ID, so two Spotify artists with the same name are one record | Accept for learning; the Web API has IDs |
| Canonical IDs depend on Chinook IDs | `ca_0059` comes from the smallest Chinook ID in a cluster. If Chinook renumbered its artists, IDs would move | Store issued IDs in a table and never recompute them |
| The MusicBrainz lookup is slow when the service is busy | 503 for most requests; a full run can take over an hour | Run it on a schedule, resuming (week 4) |
| Only 20 uncertain artist pairs were read | The rest of the review queue stays unmatched | Read the queue in batches |

## Contracts, quality and model-ready data (week 3)

| Limitation | What it means | Plan |
|---|---|---|
| No holidays for India | `public_holiday_count` is NULL for India in the weekly table | Find a second source, or accept |
| Holidays as known today | Nager.Date may show a holiday for years before it existed | Accept for learning |
| Weekly euros are rounded per cell | Total €1,733.59 against €1,733.53 per invoice | A largest-remainder split of each invoice's euros over its lines |
| Version 1 of `fct_invoice` is kept by hand | Nothing removes it on 2027-03-31; dbt only warns | A CI check on deprecation dates (week 4) |
| Check results live in the DuckDB file | A fresh build loses the quality history | Write them to a shared store once there is one (week 4) |
| The contract is checked locally only | A breaking change without a version bump fails only if someone runs dbt | CI on every pull request (week 4, V2-17) |
| Features cover a few columns | Revenue and invoice counts only; no customer attributes (they change over time) | Add as-of joins to `dim_customer` when a model needs them |

## Databricks (P4)

| Limitation | What it means | Plan |
|---|---|---|
| Only the portable part runs there | Spotify (licence), MusicBrainz, holidays and the manifest stay on DuckDB, with every model built from them | Move the public sources one at a time (`docs/consolidation.md`) |
| The raw files go through a CSV export | Databricks loads a copy made by DuckDB, not the original SQLite file and JSON responses | Load the original files into a volume |
| `_file_hash` is not set on Databricks | The volume gives no hash; the file name and run ID remain | Hash the files before upload |
| Two engines, kept equal by hand | A dialect difference can break one target only | Run `dbt build` and `compare_targets.sh` on both in CI (week 4) |
| You cannot read the transformer's tables | Checks on Databricks run as the transformer | Grant `SELECT` on the marts to a reader group |
| One OAuth secret, never rotated | If it leaks, someone can read raw and change the dbt schemas until it is deleted | Rotate it on a schedule |
