# Naming rules

## Schemas (layers)

| Schema | Holds | Rule |
| --- | --- | --- |
| `raw` | Data as it arrived (Bronze) | Source names kept as they are (`Invoice`, `InvoiceLine`) |
| later: `staging`, `marts` | Cleaned and modelled data (week 2) | `snake_case` |

## Tables

- Raw tables keep the source's name: `raw.Invoice`, `raw.rates`.
- Later layers use a prefix for the kind of table: `stg_` staging, `int_` intermediate,
  `fct_` fact (events, measures), `dim_` dimension (things that describe facts).
- Names are singular for one-thing-per-row tables in the source (`Invoice`), as Chinook does.

## Columns

- Technical columns start with an underscore: `_source`, `_loaded_at`, `_file_name`, `_file_hash`, `_run_id`.
  Anything starting with `_` describes the load, not the data.
- Source columns keep the source's name and case in `raw` (`InvoiceDate`, `date`).
- Later layers: `snake_case`, keys end in `_id`, dates in `_date`, timestamps in `_at`,
  money says its currency: `revenue_usd`, `revenue_eur`.

## Files

- Raw files: `data/raw/<source>/<period>.json`, e.g. `data/raw/rates/2009-01.json`.
- SQL questions: `sql/p1/NN_short_name.sql`, the question as a comment on the first line.
- Scripts: verb first, `load_chinook.sql`, `ingest_rates.py`, `profile_raw.sql`.
