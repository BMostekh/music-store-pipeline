# Source: Frankfurter API (ECB exchange rates)

| | |
| --- | --- |
| What | Daily euro reference rates published by the European Central Bank (ECB) |
| Owner | Frankfurter (frankfurter.dev), open source; data from the ECB. Owner here: repository owner |
| Endpoint | `https://api.frankfurter.dev/v2/rates?from=…&to=…&base=EUR&quotes=USD&providers=ecb` |
| Format | JSON list, one object per day: `{"date", "base", "quote", "rate"}` |
| Contract | `scripts/rates_contract.py` (Pydantic): exactly those 4 fields, EUR->USD |
| Loaded by | `scripts/ingest_rates.py` (API -> `data/raw/rates/YYYY-MM.json`), then `scripts/load_rates.py` (-> `raw.rates`) |
| Range | December 2008 to December 2013: 61 monthly files |
| Time zone | ECB publishes around 16:00 Central European Time; `date` is that business day |
| Access | No key, no quota. Rate-limited: the plan saw a 429 after 8 quick calls, with a wait of about 50 s |

## Grain and keys

`raw.rates`: one row per day **per file**. Not unique on `date` (see below).

## Known problems

- **Duplicate dates across files.** When a month starts on a day without a rate, the API also
  returns the last rate before it. 24 dates appear in two files: 1,327 rows, 1,303 dates.
  Raw keeps them; week 2 removes them in one place, with a test.
- **No weekends or holidays.** The ECB publishes on business days only. 1 January 2009 has no
  rate, which is why the range starts in December 2008.
- **A third-party dependency.** Limits, versions and access can change. The raw files are kept
  so everything after them can be rebuilt without calling the API.
