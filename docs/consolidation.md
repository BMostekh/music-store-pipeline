# Consolidation and platform choice (V2-13)

The starting point is two existing "lakes" that grew separately, as in many real teams:

- **Lake 1, DuckDB:** `data/music.duckdb` on a laptop. Raw, staging, marts and Gold for the music
  store, built by dbt. The files it was loaded from are in `data/raw/`.
- **Lake 2, Databricks:** the Free Edition workspace, with Unity Catalog. It holds other projects
  today, and P5 adds the taxi data in schema `taxi` of catalog `workspace`.

The target is one Medallion lakehouse on Databricks, reached without a big-bang migration.

## 1. Inventory

| Source or table | Lake 1 (DuckDB) | Lake 2 (Databricks) | Grain | Shared entities |
|---|---|---|---|---|
| Chinook (9 tables) | `raw.*` | not yet | per table | customer, artist, genre, country |
| ECB rates | `raw.rates`, files in `data/raw/rates/` | not yet | day per file | date, currency |
| Nager.Date holidays | `raw.public_holidays` | not yet | country and year | country, date |
| Spotify tracks | `raw.spotify_tracks` (learning use only) | never: its licence keeps it local | track per genre | artist |
| MusicBrainz responses | `raw.musicbrainz_artist_search` | not yet | artist | artist |
| Gold | `fct_invoice`, `gold_weekly_genre_country`, ... | not yet | see `docs/design.md` | all of the above |

The entities several sources share are the ones that need one canonical ID before anything
moves: **artist** (`map_artist`), **genre** (`dim_genre` and the crosswalk), **country**
(`country_codes`) and **date** (`dim_date`).

## 2. Connect before you copy

Read the data where it is first, so consumers can test the new platform without a copy that
starts going stale on day one.

| Option | Direction | Fits here? |
|---|---|---|
| Lakehouse Federation (Databricks queries an outside database in place) | Databricks reads Lake 1 | No: federation reaches servers (Postgres, Snowflake, ...), not a DuckDB file on a laptop |
| External location or volume over files | Databricks reads files | Yes, for the raw JSON and CSV files once they sit in cloud storage or a volume |
| DuckDB reading Unity Catalog or Delta (`delta` and `uc_catalog` extensions) | DuckDB reads Lake 2 | Yes: lets the local models compare against Databricks tables during the switch |
| Shortcuts (Microsoft Fabric) | Fabric reads either lake | Not used: optional in the plan, and it needs a Fabric trial |

So the first step is the **raw files**, not the tables: upload `data/raw/` to a Unity Catalog
volume, then build Bronze from them with `COPY INTO`. That is the same code path P4 practises.

## 3. Migrate one source at a time

| Order | Source | Why this order | Switch when |
|---|---|---|---|
| 1 | ECB rates | Small (61 files), no dependencies, a known count | 1,327 rows, 1,303 dates in both lakes |
| 2 | Chinook | Everything else joins to it | All 9 row counts match; 412 invoices, $2,328.60 |
| 3 | Holidays | Only Gold needs it | 2,249 distinct holidays |
| 4 | MusicBrainz | Depends on Chinook artist IDs | 275 responses; 186 artists matched |
| 5 | Gold | Last, when its inputs are in place | `gold_weekly_genre_country` totals match per week, genre and country |

Spotify stays in Lake 1: its terms allow learning use only, so it is not copied anywhere.

## 4. Run old and new side by side

For each source, both lakes are built for a while. A comparison query runs after every load:
row counts per table, and totals per key (per year, per genre, per country). The three numbers
from `CLAUDE.md` are the first gate: **$2,328.60, 412 invoices, 1,327 rate rows**. Week 4's
regression tests (V2-15) are this comparison as code.

## 5. Switch consumers when totals match

Consumers move one at a time, in the order of the exposures in `dbt/models/marts/_exposures.yml`:
first the analysis queries, then the planned API, last the forecasting model. Each switch is a
configuration change (a dbt target or a connection), never a change to the SQL.

## 6. Rollback

Lake 1 keeps running until the last consumer has used Lake 2 for two full load cycles without a
difference. Rolling back a consumer means pointing it at Lake 1 again. Nothing in Lake 1 is
deleted until then, and the raw files are kept in both places.

## Lakehouse or warehouse for Gold?

| | Lakehouse (Databricks, Delta) | Warehouse (Snowflake) |
|---|---|---|
| Language | SQL and Python (Spark) on the same tables | SQL; Python through Snowpark |
| Data types | Open formats (Parquet and Delta); nested and semi-structured data at home | Its own storage; `VARIANT` for semi-structured data; strong typing |
| Who writes | Data engineers, pipelines in SQL or Python, ML jobs | Mostly SQL pipelines (dbt) |
| Who reads | Analysts in SQL, data scientists in notebooks, ML training | Analysts and BI tools, in SQL |
| History | Time travel and change data feed on every table | Time travel; streams for changes |
| Cost here | Free Edition, a daily quota | A 30-day trial, then paid |

**Choice: the lakehouse.** Gold here has two kinds of reader: SQL (the API, analysis) and Python
(the feature table and a forecasting model). A lakehouse serves both from the same Delta tables
without a copy, keeps the raw JSON next to the tables, and gives change data feed for the entity
changes in V2-12. **Given up:** Snowflake's simpler SQL-only operations, and features such as
resource monitors that Free Edition does not offer. P4 runs on Databricks too (decision 23), so
its load is already the first step of this migration.

## Explain it in two minutes

"Three lakes, one lakehouse, no big bang. First I list what each lake holds and which entities
they share, and I give those entities one ID each. Then I connect before I copy: the new
platform reads the old data in place where it can, and where it cannot I start from the raw
files, not the finished tables. I move one source at a time, the smallest first, and build it in
both places. After every load a comparison checks counts and totals per key. A consumer switches
only when its numbers match, and the switch is configuration, not new SQL. The old lake stays
until every consumer has run on the new one for two full cycles, so rolling back is pointing a
consumer back."
