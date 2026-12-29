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

## 10. dbt on DuckDB, staging as views and marts as tables
- **Problem:** the cleaning and joins of week 1 were loose SQL files with no order and no tests.
- **Choice:** dbt-core 1.12.8 with dbt-duckdb 1.11.1, writing into the same `data/music.duckdb`.
- **Why:** dbt builds models in dependency order and runs tests in the same command; views keep
  staging cheap, tables keep the marts fast to query.
- **Gave up:** a second tool to learn, and staging views run again every time a mart is built.

## 11. Rate on or before the invoice date, in one intermediate model
- **Problem:** 118 invoices fall on a weekend and there is no rate on those days.
- **Choice:** `int_invoice_rates` takes the latest rate dated on or before each invoice date.
- **Why:** it is the rate that was known at the time, and the rule lives in one place.
- **Gave up:** 122 invoices use a rate from an earlier day (up to 4 days for holidays).

## 12. Customer history as a check snapshot (SCD type 2)
- **Problem:** customers move and change email; overwriting loses where they were.
- **Choice:** a dbt snapshot with the `check` strategy on the address and contact columns.
- **Why:** the source has no "updated at" column, so the only way to see a change is to compare.
- **Gave up:** history starts at the first snapshot, and changes between two runs are missed.

## 13. Genre changes: keep "as it was" and "restated"
- **Problem:** Science Fiction and Sci Fi & Fantasy were merged into one genre (taxonomy version 2).
  Reported under the old genres, the series stops in 2026 and a new one starts: a false break that a
  model would read as a real change in demand.
- **Choice:** `rpt_genre_revenue_year` shows both. "As it was" uses the genre valid on the invoice
  date; "restated" maps old genres to new ones through `genre_crosswalk` for all of history.
- **Why:** finance must be able to reproduce a past report exactly (as it was); trends and models
  need one unbroken series (restated). A test checks that the merged genre's restated revenue equals
  the two old genres' revenue in every year.
- **Gave up:** two numbers per genre, so every report must say which one it shows.

## 14. Taxonomy IDs are never reused
- **Problem:** if a retired ID is given to a new genre, old reports silently change meaning.
- **Choice:** a retired node keeps its row with `status = 'retired'`; a new or merged genre gets a
  new ID (201 for the merged genre). Chinook IDs stay 1 to 25; our groups use 100 and up.
- **Why:** an ID means the same thing forever, so history and the crosswalk stay readable.
- **Gave up:** the seed keeps growing with retired rows.

## 15. Entity resolution prefers precision
- **Problem:** artist names differ across sources, and similar names are often different artists.
- **Choice:** exact matches on a normalised name; fuzzy matches only at Jaro-Winkler 0.95 or more
  with at most 2 edits; a review band from 0.88 to 0.95 decided by a person in a seed.
- **Why:** a wrong merge silently mixes two artists' revenue; a missed match only leaves a gap that
  review can close. Of 20 pairs between 0.88 and 0.95, 19 were different artists.
- **Gave up:** a lower match rate, and a review queue that needs a person.

## 16. A featured artist belongs to the main artist
- **Problem:** Chinook credits `Santana`, `Santana Feat. Eric Clapton` and 7 more Santana records
  as separate artists.
- **Choice:** `normalize_name` drops everything from "feat." on, so they cluster into one canonical artist.
- **Why:** the store sells them as Santana records; the guest is not the artist of the album.
- **Gave up:** revenue per guest artist. Combined credits with "&" (an orchestra and its conductor)
  stay separate: neither name alone is the same entity.

## 17. MusicBrainz: 503 means "slow down", and the lookup resumes
- **Problem:** MusicBrainz answered most requests with 503 and `Retry-After: 1`, with the header
  `x-ratelimit-zone: global`: the whole service was busy, not just our client.
- **Choice:** wait at least 5, 10, 20, 40 s, up to 60 s, after each 503, longer than the server
  suggests; one file per artist, skipped on the next run.
- **Why:** waiting 1 s as told failed 8 times in a row; resuming means a stopped run loses nothing.
- **Gave up:** the full lookup took far longer than the 5 minutes the rate limit alone would need.

## 18. Holidays: national only, unknown is NULL
- **Problem:** Nager.Date lists regional holidays next to national ones, and it has no data for India.
- **Choice:** the weekly table counts only national holidays (`global = true`), as distinct dates;
  India gets `NULL` and `holidays_known = false`. Regional holidays stay in staging.
- **Why:** a holiday in one German state does not close shops in the rest of the country; and a
  0 for India would claim "no holidays", which nobody knows.
- **Gave up:** regional effects; and a column a model must handle as missing for one country.

## 19. A breaking change is a new model version
- **Problem:** `fct_invoice` named its revenue `total_usd` and `total_eur`; the metric dictionary
  and the weekly table say `revenue_usd` and `revenue_eur`.
- **Choice:** contract 2.0.0 as dbt model version 2, which keeps the table name `fct_invoice`;
  version 1 stays as a view with the old names until 2027-03-31.
- **Why:** one name per metric everywhere; consumers outside dbt get a transition period instead
  of a broken query.
- **Gave up:** a second object to maintain until the deprecation date, and readers of the plain
  table name got the new names at once (the one SQL file in this repository was moved with it).

## 20. Three severity levels, one results table
- **Problem:** not every failed check should stop the pipeline, but every one should be seen.
- **Choice:** block (dbt error), quarantine (bad rows to a `qrt_` table, counted by a warn check)
  and warn (dbt warn). Every result is appended to `analytics_audit.check_results` by an
  on-run-end hook.
- **Why:** a missing rate must stop the run; one broken Spotify row must not stop 113,999 good
  ones; a missing composer is only worth knowing. The table makes quality over time a query.
- **Gave up:** the results live in the DuckDB file, so a fresh database starts without history.

## 21. Model-ready tables are complete grids, and features look only backwards
- **Problem:** the weekly sales have gaps (most weeks have no sale for a genre and country), and a
  feature computed over all history leaks the future into training data.
- **Choice:** generate every week x genre x country and fill zeros; build features as windows
  over earlier rows only, and test them against a recomputation with a date filter.
- **Why:** a model reads a missing row as "no data", not "no sales"; and a leaked feature makes a
  model look better in testing than it can be in use.
- **Gave up:** a bigger table (37,584 rows, mostly zeros) and euros rounded per cell, 6 cents
  from the per-invoice total.

## 22. Gold's long-term home is the lakehouse
- **Problem:** two lakes (DuckDB and Databricks), and P4 adds a warehouse (Snowflake).
- **Choice:** consolidate on the Databricks lakehouse, one source at a time, side by side, with
  the raw files moved first (`docs/consolidation.md`).
- **Why:** Gold is read in SQL and in Python (features, a model); Delta serves both without a copy
  and keeps history and a change feed.
- **Gave up:** a warehouse's simpler SQL-only operation and its cost controls. (P4 was planned on
  Snowflake; it now runs on Databricks, decision 23.)

## 23. P4 runs on Databricks Free Edition, not on a Snowflake trial
- **Problem:** the plan's P4 needs a Snowflake trial; the earlier one has run out.
- **Choice:** the same steps on the Databricks Free Edition workspace: a volume and `COPY INTO`
  instead of a stage, a service principal with OAuth instead of a role and a key pair, schemas in
  the existing `workspace` catalog (Free Edition creates catalogs only in the UI), and dbt models
  made portable with small macros (`dbt/macros/portable.sql`).
- **Why:** it costs nothing, does not expire, and Gold's long-term home is the lakehouse anyway
  (decision 22). The checkpoints and numbers stay the same.
- **Gave up:** practice with warehouse sizing, auto-suspend, resource monitors, Snowflake roles
  and key pairs (`docs/databricks.md`, last section); and the four sources that stay on DuckDB.
