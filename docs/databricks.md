# Running on Databricks (P4)

P4 moves the pipeline to a cloud platform: the same raw data, the same dbt project, the same
numbers. The team plan uses a Snowflake trial; this project uses the Databricks **Free Edition**
workspace instead (decision 23). Everything runs from the laptop: the CLI, a small SQL runner and
dbt with a second target, `databricks`.

## What lives where

| | DuckDB (target `dev`) | Databricks (target `databricks`) |
|---|---|---|
| Raw | schema `raw` in `data/music.duckdb` | schema `workspace.music_raw`, files in volume `workspace.music_raw.landing` |
| dbt output | `analytics_staging`, `analytics_marts`, ... | `workspace.music_staging`, `workspace.music_marts`, ... |
| Who builds | you | the service principal `music-transformer` |
| What is built | everything | the `portable` selector: what comes from the ten raw tables only |

**Why the `workspace` catalog.** Free Edition creates catalogs only in the web UI (the API asks
for a storage location), and nothing here is created by clicking. So everything lives in the
existing catalog `workspace`, in schemas that start with `music_`.

**Why only part of the project.** The Spotify rows never leave the laptop (their licence), and
MusicBrainz, the holidays and the load manifest are not part of P4. The selector `portable` in
`dbt/selectors.yml` leaves out every model built from those four sources: 26 models, 2
snapshots, 6 seeds and their tests run on Databricks.

## Rights

| Who | May | May not |
|---|---|---|
| You (workspace admin) | Run `databricks_setup.sql`, load raw, run the second-load simulation | Read the tables the transformer built: in Unity Catalog the creator owns a table, and an admin needs a grant like anyone else |
| `music-transformer` (dbt) | `USE CATALOG`; `USE SCHEMA` and `SELECT` on `music_raw`; `USE SCHEMA` and `CREATE TABLE` on the six dbt schemas; use the Starter Warehouse | Change raw tables or files, create schemas, grant rights |

Grants on a schema cover tables created in it later. Snowflake needs `FUTURE` grants for that.
The schemas dbt builds into are created by the setup script, so the transformer needs no right to
create schemas. The audit macro checks that a schema exists before it tries to create one.

## How to run

From the repository root. `.env` (gitignored) holds the host, warehouse, schema names and the
transformer's client ID and secret; nothing of it is in Git.

```
bash scripts/databricks_setup.sh                      # once, by you: principal, secret, schemas, grants
bash scripts/export_raw_csv.sh                        # 10 CSV files from a clean DuckDB raw layer
.venv/bin/python scripts/databricks_sql.py scripts/databricks_load.sql --upload data/export
cd dbt && set -a && source ../.env && set +a
../.venv/bin/dbt build --target databricks --selector portable
cd .. && .venv/bin/python scripts/databricks_sql.py scripts/databricks_simulate_second_load.sql
cd dbt && ../.venv/bin/dbt build --target databricks --selector portable && cd ..
bash scripts/compare_targets.sh                       # checkpoint 2: both engines, line by line
```

`scripts/databricks_sql.py` runs a SQL file statement by statement on the warehouse, stops at the
first failure, and prints results. `--as transformer` logs in as the service principal.

## The load

`export_raw_csv.sh` builds a throwaway DuckDB file from the source files and exports the ten
tables from it, so the files never contain the simulated customer changes. `databricks_load.sql`
creates the raw tables with explicit types and runs one `COPY INTO` per file:

- `mode FAILFAST`: a row that does not parse stops the load. The default (`PERMISSIVE`) would load
  it with NULLs and say nothing.
- `escape '"'`: DuckDB writes a quote inside a value as `""`; Spark's CSV reader expects `\"`.
  20 track names contain a quote.
- `cast(...)`: ANSI mode, on in SQL warehouses, makes a value that does not fit an error.
- Every expression has an alias: **COPY INTO matches columns by name, not by position.** The
  first run failed on exactly this.
- A second `COPY INTO` of the same files loads 0 rows: Databricks remembers which files it loaded.
  `COPY_OPTIONS ('force' = 'true')` loads them again (after emptying the table).

## What changed in dbt to run on both

| Difference | DuckDB | Databricks | Where |
|---|---|---|---|
| Array literal | `[x]` | `array(x)` | macro `array_of`, `int_genre_paths` |
| Element at a position (1-based) | `arr[i]` | `element_at(arr, i)` | macro `array_at`, `dim_genre` |
| Array length | `len()` | `size()` | macro `array_len` |
| ISO weekday | `extract(isodow ...)` | `extract(dayofweek_iso ...)` | macro `iso_day_of_week`, `dim_date` |
| Accents removed | `strip_accents()` | none: `translate()` with a list of letters | macro `strip_accents`, `normalize_name` |
| Replace every regex match | `regexp_replace(..., 'g')` | always all; a 4th argument is a position | macros `regex_replace_all`, `regex_replace_once` |
| Backslash in a regex | `'\s'` | `r'\s'` (raw literal) | the same macros |
| Date difference | `datediff('day', a, b)` | different argument form | `dbt.datediff`, `feat_customer_week` |
| `varchar` without a length | yes | no: `string` | `int_artist_clusters`, the `fct_invoice` contract, the audit table |
| `timestamptz` | yes | no: `timestamp` | macro `timestamp_tz_type`, audit table |

Recursive CTEs, `qualify`, `group by all`, `filter (where ...)` and `array_append` work on both
unchanged. The DuckDB build gives exactly the same output as before these changes.

## Results

| Check | Expected | Databricks |
|---|---|---|
| Raw row counts (`assert_raw_counts_match`) | Album 347, Artist 275, Customer 59, Employee 8, Genre 25, Invoice 412, InvoiceLine 2,240, MediaType 5, Track 3,503, rates 1,327 | all ten match |
| Rejected rows | 0 | 0 (FAILFAST: any would have stopped the load) |
| A second `COPY INTO` | 0 rows | 0 rows, all ten tables |
| `dbt build --selector portable` | no errors | PASS=112 WARN=1 ERROR=0 (the expected 978 tracks without a composer) |
| Marts after the second load | 412 invoices, $2,328.60, €1,733.53, 61 customer versions | identical on all 18 checks of `compare_targets.sh`, including revenue per year, the genre report, the feature table and 265 canonical artists |
| Customer 1 | Luís, with the accent | Luís |

## Cost

On Free Edition, cost means the daily usage quota. The Starter Warehouse is serverless, 2X-Small,
one cluster, and stops after 10 minutes idle; none of that can be changed here, and there are no
budgets that stop it.

- The whole of P4 (load, two dbt builds, checks) was about 400 queries and 4 minutes of warehouse
  time. The slowest P4 query took 13 seconds.
- `system.billing.usage` is readable in this workspace. It lags by several hours; the SQL
  warehouse uses about 1.6 DBU on a normal day across all projects.
- Query history: `databricks api get "/api/2.0/sql/history/queries?include_metrics=true"`.

**On a paid workspace** I would set the smallest size, auto-stop after 5 to 10 minutes, and a
budget with an alert from day one. Not 5 seconds: every start takes time and the next query
waits for it.

## What this does not practise (compared with the Snowflake plan)

- Choosing a warehouse size, auto-suspend and a resource monitor (fixed on Free Edition)
- Snowflake's role hierarchy and `FUTURE` grants
- Key-pair authentication (here: OAuth for a service principal)
- Snowflake's own SQL (upper-case names, `VARIANT` paths)
