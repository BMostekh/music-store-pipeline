# Metric dictionary

Each metric is defined once, here. A query or model that reports one of these uses this
definition; if it needs a different one, it gets a new name and a new entry.

Owner of all metrics: the repository owner.

## Revenue (USD)

| | |
| --- | --- |
| Meaning | Money customers paid, in US dollars, as invoiced. No tax or refunds exist in the source |
| Formula | `sum(Invoice.Total)` at invoice grain, or `sum(InvoiceLine.UnitPrice * InvoiceLine.Quantity)` at line grain. Both total **$2,328.60** |
| Grain | Invoice (`Invoice.Total`) or invoice line (`UnitPrice * Quantity`). Use lines when grouping by track, album, artist or genre: one invoice can hold several of each |
| Date | `Invoice.InvoiceDate` (no payment date exists) |
| Rounding | Exact: amounts are `DECIMAL(10,2)`, sums need no rounding |
| Source columns | `raw.Invoice.Total`; `raw.InvoiceLine.UnitPrice`, `raw.InvoiceLine.Quantity` |
| Watch out | Never `sum(Invoice.Total)` after joining `InvoiceLine`: fan-out gives $20,848.62 |
| In the marts | `fct_invoice.revenue_usd` (`total_usd` in the deprecated version 1); `fct_invoice_line.line_total_usd`; `gold_weekly_genre_country.revenue_usd` |
| Used by | P1 questions 3, 4, 5, 6, 8, 10, 11, 13 |

## Revenue (EUR)

| | |
| --- | --- |
| Meaning | The same revenue converted to euros with the ECB reference rate |
| Euro rule | For each invoice, take the **latest rate on or before the invoice date** (`raw.rates.date <= InvoiceDate`), then `round(Invoice.Total / rate, 2)`: **rounded per invoice**, then summed |
| Why "on or before" | No rate on weekends and holidays (e.g. 1 Jan 2009); never use a later rate, which was not known yet |
| Why divide | The rate is US dollars per 1 euro, so euros = dollars / rate |
| Grain | Invoice |
| Expected | **€1,733.53** over all 412 invoices (week 2 checks this) |
| Source columns | `raw.Invoice.Total`, `raw.Invoice.InvoiceDate`, `raw.rates.date`, `raw.rates.rate` |
| Watch out | `raw.rates` has 24 duplicate dates (same rate twice): deduplicate before joining, or the join fans out |
| In the marts | `fct_invoice.revenue_eur` (`total_eur` in version 1). The weekly table rounds per cell instead: see below |

## Number of invoices

| | |
| --- | --- |
| Formula | `count(*)` over `raw.Invoice`, or `count(DISTINCT InvoiceId)` after any join |
| Grain | Invoice |
| Expected | **412** |
| Source columns | `raw.Invoice.InvoiceId` |
| Used by | P1 question 3 |

## Average invoice value (USD)

| | |
| --- | --- |
| Formula | Revenue (USD) at invoice grain / number of invoices = `avg(Invoice.Total)` |
| Grain | Invoice |
| Rounding | Round the result to 2 decimals, once, at the end: **$5.65** |
| Source columns | `raw.Invoice.Total` |
| Watch out | Not the average line value, and not an average of averages per customer |
| Used by | P1 question 3 |

## Share of revenue by genre

| | |
| --- | --- |
| Formula | Line revenue of the genre / total line revenue. Shares of all genres add up to 100% |
| Grain | Genre (via `InvoiceLine` -> `Track` -> `Genre`) |
| Rounding | Compute from unrounded sums; round only for display, to 1 decimal place of a percent |
| Example | Rock: $826.65 / $2,328.60 = 35.5% |
| Source columns | `raw.InvoiceLine.UnitPrice`, `raw.InvoiceLine.Quantity`, `raw.Track.GenreId`, `raw.Genre.Name` |
| Used by | P1 question 6 (as amounts) |

## Customers

| | |
| --- | --- |
| Formula | `count(DISTINCT CustomerId)`. Always DISTINCT after joining invoices: each customer has several |
| Expected | **59** customers, all with at least one invoice |
| Used by | P1 questions 2, 8 |

## Revenue (EUR) in the weekly table

| | |
| --- | --- |
| Meaning | Euro revenue for one week, top-level genre and country |
| Formula | Each line: `line_total_usd / usd_per_eur`, with its invoice's rate. Summed per cell, then rounded to cents **per cell** |
| Why not per invoice | One invoice can hold lines of several genres, so its rounded euro total cannot be split across cells exactly |
| Expected | **€1,733.59** over all cells, 6 cents from €1,733.53. Allowed gap: €1.00 (`assert_weekly_euros_within_tolerance`, warn) |
| Model | `gold_weekly_genre_country.revenue_eur` |

## Public holidays in a week

| | |
| --- | --- |
| Meaning | How many days of the week were national public holidays in the billing country |
| Formula | `count(DISTINCT holiday_date)` of holidays with `is_national` in the ISO week (Monday to Sunday) |
| Whose day | The country's own calendar: holiday dates have no time and no time zone |
| Unknown | `NULL`, with `holidays_known = false`, where no source covers the country (India). Never 0 |
| Source | Nager.Date (`docs/sources/nager-date.md`), `stg_public_holidays` |
| Model | `gold_weekly_genre_country.public_holiday_count` |
