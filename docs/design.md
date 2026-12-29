# Star schema design (project 3)

The dbt project in `dbt/` turns the raw layer into a star schema in `data/music.duckdb`.
Run it with `cd dbt && ../.venv/bin/dbt build --profiles-dir .`

## Layers

| Layer | Schema | Built as | Job |
|---|---|---|---|
| Staging | `analytics_staging` | views | One model per raw table: snake_case names, money as `DECIMAL`, one row per rate date |
| Intermediate | `analytics_intermediate` | views | `int_invoice_rates`: the rate on or before each invoice date |
| Marts | `analytics_marts` | tables | The facts and dimensions people query |
| Snapshots | `analytics_snapshots` | table | `snap_customers`: every version of every customer |

## Grain

The grain is what one row means. Every count and sum depends on it.

| Table | One row is | Rows | Key |
|---|---|---|---|
| `fct_invoice` | one invoice (contract 2.0.0; version 1 is a view, `fct_invoice_v1`) | 412 | `invoice_id` |
| `fct_invoice_line` | one track on one invoice | 2,240 | `invoice_line_id` |
| `dim_customer` | one version of one customer | 59, then 61 after the second load | `customer_key` |
| `dim_track` | one track, with its album, artist, genre and media type | 3,503 | `track_id` |
| `dim_date` | one calendar day, 2009 to 2013 | 1,826 | `date_day` |
| `gold_weekly_genre_country` | one ISO week, top-level genre and country, every combination | 37,584 (261 x 6 x 24) | `week_start, genre_id, country_code` |
| `feat_customer_week` | one customer and ISO week | 15,399 (59 x 261) | `customer_id, week_start` |

Rules that follow from the grain:
- Revenue comes from `fct_invoice.revenue_usd` or from `fct_invoice_line.line_total_usd`, never from
  `fct_invoice` after a join to the lines: that repeats each invoice once per line.
- `dim_customer` has several rows per customer. Join it on `is_current` for "where the customer is
  now", or on `customer_id` and the date range for "where they were then". A join on
  `customer_id` alone gives 426 invoices and $2,405.84.
- Euros are rounded per invoice, then summed: €1,733.53 in total.

## Checks that must always hold

| Check | Where |
|---|---|
| 412 invoices, $2,328.60 and €1,733.53 | `tests/assert_revenue_reconciles.sql` |
| Every invoice has a rate | `tests/assert_every_invoice_has_a_rate.sql` |
| One current version per customer | `tests/assert_one_current_version_per_customer.sql` |
| One rate per date | `unique` on `stg_rates.rate_date` |

## What this model cannot answer

1. **Revenue by country at the time of sale, for invoices before the first snapshot.** History
   starts when the snapshot first ran, so every invoice from 2009 to 2013 joins to a version that
   starts later. Customer 1 shows as Brazil for all its invoices only because the first snapshot
   happened to record Brazil; there is no record of where anyone lived in 2009.
2. **Revenue in euros on the day of payment, or in any currency other than EUR.** We hold one
   pair (EUR to USD) and use the rate on or before the invoice date. The source has no payment
   dates and no other currencies.

## Genre taxonomy (V2-6 to V2-8)

- `dbt/seeds/genre_hierarchy.csv`: parent-child form, `node_id, parent_id, name, level, status,
  taxonomy_version`. All 25 Chinook genres sit under 6 groups below one root, 4 levels deep.
- `int_genre_paths`: a recursive CTE walks from the root and records each node's path.
- `dim_genre`: the flattened form, one column per level (`level_1_name` to `level_4_name`). A node
  above level 4 repeats itself in the deeper columns, so a group by any level counts each track once.
- `snap_genre_hierarchy`: every version of every node (SCD type 2).
- `genre_crosswalk` and `rpt_genre_revenue_year`: revenue per year and node at every level, as it
  was and restated (decision 13). Every level adds up to $2,328.60 in both views.
- `rel_edges` and `docs/ontology.md`: the relationships and the rules they obey.

| `rpt_genre_revenue_year` | One row is | Key |
|---|---|---|
| | one year, one level, one node at that level | `invoice_year`, `level`, `node_id` |

Sum `rpt_genre_revenue_year` within one level only: summing across levels counts the same
revenue up to 4 times.

## Model-ready Gold (V2-11)

- `gold_weekly_genre_country` is a **complete grid**: every ISO week of 2009 to 2013 (from
  2008-12-29, the Monday of 2009-W01, to the week of 2013-12-23) for each of the 6 top-level genres
  and 24 countries, with zeros where nothing was sold. A model cannot learn from a gap, and a
  missing row is not the same as a zero. `assert_weekly_grid_is_complete` counts the expected size
  from the sources; `assert_weekly_revenue_reconciles` checks $2,328.60.
- Genres are **restated** (today's taxonomy), so the series has no break at the genre merge.
- `invoice_count` does not add up across genres: an invoice with lines in two genres counts in both.
- `feat_customer_week` is **point-in-time correct**: every feature is a window over the same
  customer's earlier weeks, so a row never sees an invoice after its `as_of_date`.
  `assert_no_feature_uses_a_later_invoice` recomputes every feature from `fct_invoice` with a date
  filter. Changing one window to look at the whole history made it fail on 13,550 rows.

Contracts: `docs/contracts.md`. Checks and severities: `docs/quality.md`.
