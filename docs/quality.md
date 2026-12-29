# Quality checks and severities

Every check is a dbt test. Each one has a **severity level**, which says what happens when it
finds rows, and a **kind**, which says what it protects. Every result of every run is stored in
`analytics_audit.check_results` (`dbt/macros/log_check_results.sql`, run at the end of each
`dbt build` or `dbt test`).

## Severity levels

| Level | What happens | dbt setting | Use it for | Seen triggering |
|---|---|---|---|---|
| **block** | The run fails; everything downstream is skipped | `severity: error` (default) | Data that must never reach a consumer: a missing rate, a broken key, totals that do not reconcile | Rates before 2009-01-06 deleted (on a copy): `assert_every_invoice_has_a_rate` failed with 8 invoices, 25 downstream steps skipped |
| **quarantine** | Bad rows go to a `qrt_` table; good rows continue | the row rules in a macro, plus a check with `severity: warn` and `meta.severity_level: quarantine` that counts the rows waiting | Row-level problems a person can review later | `qrt_spotify_tracks` holds 1 row: source row 65900, no artist, album or track name, duration 0 |
| **warn** | The run finishes with a warning | `severity: warn` | Signals worth a look | `not_null_dim_track_composer`: 978; `assert_spotify_tempo_is_positive`: 157 (138 in the genre "sleep") |

## Kinds of check

| Kind | Protects | Examples |
|---|---|---|
| completeness | nothing missing | `assert_every_invoice_has_a_rate`, `assert_weekly_grid_is_complete`, `assert_raw_loaded_within_30_days` (freshness), every `not_null` |
| consistency | the same number everywhere | `assert_revenue_reconciles`, `assert_weekly_revenue_reconciles`, `assert_weekly_euros_within_tolerance`, every `unique` |
| referential_integrity | every reference exists | every `relationships` test |
| semantic | the rules of the business | the ontology rules r1 to r6 (`docs/ontology.md`), `accepted_values`, the Spotify row rules |

A check's kind comes from `meta.check_kind`, from the kind of generic test, or defaults to
consistency for a singular test.

## The results table

`analytics_audit.check_results`: one row per check per run. It only grows.

| Column | Meaning |
|---|---|
| `run_id` | dbt's invocation ID: one per `dbt build` |
| `checked_at` | when the run started |
| `check_name`, `models` | the test, and the models, seeds or sources it reads |
| `check_kind`, `severity_level` | as above |
| `status` | `pass`, `fail`, `warn`, `error` or `skipped` (skipped: something upstream was blocked) |
| `rows_failed` | rows the check returned |

Quality over time:

```sql
select checked_at, severity_level,
       count(*) filter (where status in ('fail', 'warn')) as checks_triggered,
       sum(rows_failed) filter (where status in ('fail', 'warn')) as rows_flagged
from analytics_audit.check_results
group by all
order by checked_at, severity_level;
```

The table lives in `data/music.duckdb`, so a fresh database starts it empty.
