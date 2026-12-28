# Source: Nager.Date (public holidays)

| | |
| --- | --- |
| What | Public holidays per country and year |
| Owner | Nager.Date (date.nager.at), open source (MIT code). Owner here: repository owner |
| Endpoint | `https://date.nager.at/api/v3/PublicHolidays/{year}/{countryCode}` |
| Format | JSON list, one object per holiday: `date, localName, name, countryCode, fixed, global, counties, launchYear, types` |
| Contract | `Holiday` in `scripts/ingest_holidays.py` (Pydantic, extra fields forbidden); the country must match and the date must lie within the year, give or take 7 days |
| Loaded by | `scripts/ingest_holidays.py 2008 2013` (API -> `data/raw/holidays/<year>-<CC>.json`), then `scripts/load_holidays.sql` (-> `raw.public_holidays`, one row per file) |
| Range | 2008 to 2013 for the 23 covered billing countries: 138 files. 2008 is needed because ISO week 1 of 2009 starts on 2008-12-29 |
| Countries | From `dbt/seeds/country_codes.csv`, where `holiday_source = 'nager'` |
| Access | No key, no sign-up, no published rate limit; the script waits 0.5 s between requests |
| Terms | Free for private and non-profit projects; you may not use the data to run your own holiday portal |

## Profile (28 December 2026)

| Check | Result |
| --- | --- |
| Files | 138 (23 countries x 6 years) |
| Holiday rows in all files | 2,261 |
| Distinct (country, date, name) | 2,249 |
| National holidays (`global = true`) | 1,672 |
| A date outside its list's year | 1 (US, New Year's Day 2011 observed on 2010-12-31) |

## Known problems

- **India is not covered.** Nager.Date has no data for IN. The weekly table shows
  `public_holiday_count = NULL` and `holidays_known = false` for India: unknown, not zero.
- **Regional holidays.** Many holidays hold only in some states or regions (`global = false`,
  with `counties`). Only national holidays count in `gold_weekly_genre_country`; the rest stay in
  `stg_public_holidays` with `is_national = false`.
- **The same holiday listed twice.** 12 rows repeat a holiday in one list, once per group of
  regions. Raw keeps them; `stg_public_holidays` keeps one row per country, date and name.
- **Observed dates cross the year.** When a holiday falls on a weekend, some countries observe it
  on a weekday, which can be in the year before. The contract allows 7 days on either side.
- **Today's view of the past.** The API returns holidays as it knows them now; a holiday added or
  moved later may be shown for years when it did not yet exist (`launchYear` marks some).
