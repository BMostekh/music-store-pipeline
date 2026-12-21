# Decisions

Each decision: the problem, the options, the choice, why, and what we gave up.

## 1. DuckDB as the local database
- **Problem:** we need a SQL database for learning that costs nothing and needs no server.
- **Options:** SQLite, Postgres in a container, DuckDB.
- **Choice:** DuckDB.
- **Why:** fast for counting and summing, reads SQLite, JSON and Parquet directly, one file.
- **Gave up:** no multi-user server; some SQL differs from cloud warehouses (week 3).

## 2. Raw layer in schema `raw`, 9 tables
- **Problem:** where loaded source data lives, and how much of it.
- **Choice:** schema `raw`, only the 9 tables the questions use; Playlist and PlaylistTrack left out.
- **Why:** a separate schema keeps "as it arrived" apart from what we build; unused tables are noise.
- **Gave up:** playlists would need a reload if a later question uses them.

## 3. Money as DECIMAL(10,2) in raw
- **Problem:** SQLite stores prices as floating point, so sums drift (0.99 is not exact).
- **Options:** keep DOUBLE in raw and cast later; cast on load.
- **Choice:** cast on load.
- **Why:** every query gets exact cents; the values do not change, only their type.
- **Gave up:** raw is not byte-for-byte the source type for three columns.

## 4. Chinook release 1.4.5
- **Problem:** newer releases date invoices 2021 to 2025; the rates cover 2008 to 2013.
- **Choice:** release 1.4.5, invoices dated 2009 to 2013.
- **Why:** every expected number in the plan, and the euro conversion in week 2, depend on those dates.
- **Gave up:** the newest release of the sample data.

## 5. One raw file per month, replaced, written atomically
- **Problem:** reruns must not duplicate data, and a crash must not leave half a file.
- **Choice:** `data/raw/rates/YYYY-MM.json`, written to a temporary file and renamed.
- **Why:** a month is the natural unit to redo; rename is atomic within one folder.
- **Gave up:** one request per month (61 calls) instead of one large request.

## 6. Raw keeps duplicate dates
- **Problem:** 24 dates appear in two monthly files.
- **Choice:** keep them in raw; deduplicate in week 2, in one place, with a test.
- **Why:** raw must show what the source sent; a fix in raw hides what really happened.
- **Gave up:** `raw.rates` is not unique on `date`; anyone using it must know that.

## 7. Retry on 429, 5xx and network errors only
- **Problem:** the API rate-limits; retrying too eagerly gets us blocked, too timidly loses data.
- **Choice:** wait for `Retry-After` (seconds or date), else backoff with full jitter;
  at most 6 tries and 300 s of waiting per month; never retry other 4xx.
- **Why:** other 4xx mean our request is wrong, so retrying cannot help.
- **Gave up:** a run can fail if the API is down for more than 5 minutes; rerun it then.

## 8. The API response is a contract
- **Problem:** if the provider renames a field, a naive load writes empty rows and nothing fails.
- **Choice:** a Pydantic model with exactly the 4 fields, checked before writing and before loading.
- **Why:** fail loudly at the edge, with a message that names the month and the field.
- **Gave up:** an added field also stops the run (`extra="forbid"`), so we must update the contract.

## 9. Technical columns and a load manifest in raw
- **Problem:** when a number looks wrong, we need to know which file and which run it came from.
- **Choice:** `_source`, `_loaded_at`, `_file_name`, `_file_hash`, `_run_id` on every raw row;
  `raw.load_manifest` with one row per table or file per run.
- **Why:** they describe the load, not the data, so they belong in raw; corrections do not.
- **Gave up:** a few more columns, and the manifest grows with every run.
