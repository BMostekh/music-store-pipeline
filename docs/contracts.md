# Data contracts

A data contract is a written agreement between whoever produces a table and whoever uses it.
Here it lives next to the code, in the model's YAML, and dbt checks the schema part on every build.

| Table | Version | Contract in | Enforced |
|---|---|---|---|
| `fct_invoice` | 2.0.0 (version 1.0.0 deprecated) | `dbt/models/marts/_marts.yml` | names, types, not-null keys |
| `gold_weekly_genre_country` | 1.0.0 | `dbt/models/marts/_marts.yml` | names, types, not-null keys |

## The five parts

| Part | Where | Checked how |
|---|---|---|
| Schema: names, types, nullability | `columns` with `data_type` and `constraints`, `contract: {enforced: true}` | dbt stops the build if the SQL returns another column name, type or number of columns |
| Meaning | each column's `description`; the metrics in `docs/metrics.md` | review |
| Quality guarantees | `meta.guarantees`: unique key, reconciliation, freshness | dbt tests (`docs/quality.md`) |
| Version and change policy | `meta.contract_version`, `meta.change_policy`, dbt model versions | review; week 4 adds a CI check |
| Owner and consumers | `meta.owner`, `meta.consumers`, and the exposures in `dbt/models/marts/_exposures.yml` | `dbt ls --select fct_invoice+` lists the models that read it |

## Semantic versioning

| Change | Version step | Example |
|---|---|---|
| A column removed or renamed, a type changed, or a meaning changed | **major**: 1.x -> 2.0.0, published as a new model version | `total_usd` renamed `revenue_usd` |
| A new optional column | **minor**: 2.0 -> 2.1 | adding `invoice_week` |
| A fix that keeps names and meaning | **patch**: 2.1.0 -> 2.1.1 | a corrected description, a faster query |

## How a breaking change is released: fct_invoice 1 -> 2

1. `fct_invoice_v2.sql` holds the logic with the new names (`revenue_usd`, `revenue_eur`, the
   names in the metric dictionary). `latest_version: 2`, and version 2 keeps the plain table name
   `analytics_marts.fct_invoice` (`alias`), so `ref('fct_invoice')` and SQL readers get version 2.
2. `fct_invoice_v1.sql` is a **view** over version 2 with the old names. No logic is copied: one
   definition, two shapes. It is deprecated: `deprecation_date: 2027-03-31`. Until then a consumer
   that cannot move yet reads `analytics_marts.fct_invoice_v1` or `ref('fct_invoice', v=1)`.
3. The consumers in this repository were moved in the same change: `feat_customer_week`, two tests
   and `sql/p3/04_revenue_per_year.sql`. `int_line_genre` and `gold_weekly_genre_country` use no
   renamed column.
4. After the deprecation date, version 1 and its YAML are deleted in a change of its own.

## Seen working

Renaming `revenue_usd` in `fct_invoice_v2.sql` stops the build before the table is replaced:

```
This model has an enforced contract that failed.
| column_name     | definition_type | contract_type | mismatch_reason       |
| revenue_dollars | DECIMAL(10,2)   |               | missing in contract   |
| revenue_usd     |                 | DECIMAL(10,2) | missing in definition |
```

The 19 tests and models after it were skipped, and the old table stayed in place.

## Limits

- The not-null `constraints` are enforced on tables only. dbt warns "Constraint types are not
  supported for view materializations" for the version 1 view; that warning is expected.
- The contract checks the shape, not the numbers. The numbers are guarded by the tests in
  `docs/quality.md`; week 4 adds regression tests that compare a branch with `main`.
