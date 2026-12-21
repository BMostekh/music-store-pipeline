# Glossary

| Term | Meaning here |
| --- | --- |
| Raw layer (Bronze) | Schema `raw`: data exactly as the source sent it, plus technical columns. Never corrected. |
| Technical columns | `_source`, `_loaded_at`, `_file_name`, `_file_hash`, `_run_id`: describe the load, not the data. |
| Run | One execution of a load script. Identified by `_run_id`. |
| Load manifest | `raw.load_manifest`: one row per table or file per run, with row count and status. A log that only grows. |
| Grain | What one row of a table stands for, e.g. "one invoice" or "one track on an invoice". |
| Fan-out | A join that repeats rows of one side, so a sum over that side counts it several times. Gives no error. |
| Orphan | A foreign key value that points to no row in the parent table. |
| Idempotent | Running twice gives the same result as running once. |
| Atomic write | Write to a temporary file, then rename: readers see the old file or the whole new one, never half. |
| Contract | The shape we expect from a source (fields, types). Checked by `scripts/rates_contract.py`. |
| Rate | ECB reference rate, US dollars per 1 euro (EUR->USD). 1.3866 means 1 EUR = 1.3866 USD. |
| ECB business day | A day the European Central Bank publishes a rate. No rates on weekends and TARGET holidays. |
| Retry-After | HTTP header on a 429 or 503: how long to wait, in seconds or as a date. |
| Backoff with jitter | Waiting longer after each failure, by a random amount, so clients do not retry in step. |
| Retry budget | The most time one month may spend waiting on retries before the run gives up. |
| Revenue | See `docs/metrics.md`. |
