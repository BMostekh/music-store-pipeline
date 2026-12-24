# Answers

## Project 1

Queries are in `sql/p1/`. Build the database first, from the repository root:
`duckdb -bail data/music.duckdb < scripts/load_chinook.sql`.

The source is Chinook release 1.4.5, whose invoices are dated 2009 to 2013, as the plan expects.

### 1. Rows per table

| table_name | row_count |
| --- | --- |
| Album | 347 |
| Artist | 275 |
| Customer | 59 |
| Employee | 8 |
| Genre | 25 |
| Invoice | 412 |
| InvoiceLine | 2240 |
| MediaType | 5 |
| Track | 3503 |

### 2. Countries with the most customers

| Country | customers |
| --- | --- |
| USA | 13 |
| Canada | 8 |
| Brazil | 5 |
| France | 5 |
| Germany | 4 |

### 3. Revenue summary

| total_revenue | invoices | avg_invoice |
| --- | --- | --- |
| 2328.60 | 412 | 5.65 |

### 4. Revenue per year

| invoice_year | revenue |
| --- | --- |
| 2009 | 449.46 |
| 2010 | 481.45 |
| 2011 | 469.58 |
| 2012 | 477.53 |
| 2013 | 450.58 |

### 5. Top five artists by revenue

Path: InvoiceLine → Track → Album → Artist.

| artist | revenue |
| --- | --- |
| Iron Maiden | 138.60 |
| U2 | 105.93 |
| Metallica | 90.09 |
| Led Zeppelin | 86.13 |
| Lost | 81.59 |

### 6. Top five genres by revenue

| genre | revenue |
| --- | --- |
| Rock | 826.65 |
| Latin | 382.14 |
| Metal | 261.36 |
| Alternative & Punk | 241.56 |
| TV Shows | 93.53 |

### 7. Tracks never sold

1,519 of 3,503 tracks (43%).

| unsold_tracks |
| --- |
| 1519 |

### 8. Sales support agents

| agent | customers | revenue |
| --- | --- | --- |
| Jane Peacock | 21 | 833.04 |
| Margaret Park | 20 | 775.40 |
| Steve Johnson | 18 | 720.16 |

### 9. Who reports to whom

Andrew Adams has no manager.

| employee | title | manager |
| --- | --- | --- |
| Andrew Adams | General Manager |  |
| Nancy Edwards | Sales Manager | Andrew Adams |
| Jane Peacock | Sales Support Agent | Nancy Edwards |
| Margaret Park | Sales Support Agent | Nancy Edwards |
| Steve Johnson | Sales Support Agent | Nancy Edwards |
| Michael Mitchell | IT Manager | Andrew Adams |
| Robert King | IT Staff | Michael Mitchell |
| Laura Callahan | IT Staff | Michael Mitchell |

### 10. Top customer per country

24 rows, one per country. In the United Kingdom, Emma Jones, Phil Hughes and Steve Murray tie
at 37.62; the lowest CustomerId is shown.

| Country | customer | revenue |
| --- | --- | --- |
| Argentina | Diego Gutiérrez | 37.62 |
| Australia | Mark Taylor | 37.62 |
| Austria | Astrid Gruber | 42.62 |
| Belgium | Daan Peeters | 37.62 |
| Brazil | Luís Gonçalves | 39.62 |
| Canada | François Tremblay | 39.62 |
| Chile | Luis Rojas | 46.62 |
| Czech Republic | Helena Holý | 49.62 |
| Denmark | Kara Nielsen | 37.62 |
| Finland | Terhi Hämäläinen | 41.62 |
| France | Isabelle Mercier | 40.62 |
| Germany | Fynn Zimmermann | 43.62 |
| Hungary | Ladislav Kovács | 45.62 |
| India | Manoj Pareek | 38.62 |
| Ireland | Hugh O'Reilly | 45.62 |
| Italy | Lucas Mancini | 37.62 |
| Netherlands | Johannes Van der Berg | 40.62 |
| Norway | Bjørn Hansen | 39.62 |
| Poland | Stanisław Wójcik | 37.62 |
| Portugal | João Fernandes | 39.62 |
| Spain | Enrique Muñoz | 37.62 |
| Sweden | Joakim Johansson | 38.62 |
| USA | Richard Cunningham | 47.62 |
| United Kingdom | Emma Jones | 37.62 |

### 11. Revenue per month with running total

The last running total equals the total revenue in question 3.

| invoice_month | revenue | running_total |
| --- | --- | --- |
| 2009-01-01 | 35.64 | 35.64 |
| 2009-02-01 | 37.62 | 73.26 |
| 2009-03-01 | 37.62 | 110.88 |
| 2009-04-01 | 37.62 | 148.50 |
| 2009-05-01 | 37.62 | 186.12 |
| 2009-06-01 | 37.62 | 223.74 |
| 2009-07-01 | 37.62 | 261.36 |
| 2009-08-01 | 37.62 | 298.98 |
| 2009-09-01 | 37.62 | 336.60 |
| 2009-10-01 | 37.62 | 374.22 |
| 2009-11-01 | 37.62 | 411.84 |
| 2009-12-01 | 37.62 | 449.46 |
| 2010-01-01 | 52.62 | 502.08 |
| 2010-02-01 | 46.62 | 548.70 |
| 2010-03-01 | 44.62 | 593.32 |
| 2010-04-01 | 37.62 | 630.94 |
| 2010-05-01 | 37.62 | 668.56 |
| 2010-06-01 | 37.62 | 706.18 |
| 2010-07-01 | 37.62 | 743.80 |
| 2010-08-01 | 37.62 | 781.42 |
| 2010-09-01 | 36.63 | 818.05 |
| 2010-10-01 | 37.62 | 855.67 |
| 2010-11-01 | 37.62 | 893.29 |
| 2010-12-01 | 37.62 | 930.91 |
| 2011-01-01 | 37.62 | 968.53 |
| 2011-02-01 | 37.62 | 1006.15 |
| 2011-03-01 | 37.62 | 1043.77 |
| 2011-04-01 | 51.62 | 1095.39 |
| 2011-05-01 | 42.62 | 1138.01 |
| 2011-06-01 | 50.62 | 1188.63 |
| 2011-07-01 | 37.62 | 1226.25 |
| 2011-08-01 | 37.62 | 1263.87 |
| 2011-09-01 | 37.62 | 1301.49 |
| 2011-10-01 | 37.62 | 1339.11 |
| 2011-11-01 | 23.76 | 1362.87 |
| 2011-12-01 | 37.62 | 1400.49 |
| 2012-01-01 | 37.62 | 1438.11 |
| 2012-02-01 | 37.62 | 1475.73 |
| 2012-03-01 | 37.62 | 1513.35 |
| 2012-04-01 | 37.62 | 1550.97 |
| 2012-05-01 | 37.62 | 1588.59 |
| 2012-06-01 | 37.62 | 1626.21 |
| 2012-07-01 | 39.62 | 1665.83 |
| 2012-08-01 | 47.62 | 1713.45 |
| 2012-09-01 | 46.71 | 1760.16 |
| 2012-10-01 | 42.62 | 1802.78 |
| 2012-11-01 | 37.62 | 1840.40 |
| 2012-12-01 | 37.62 | 1878.02 |
| 2013-01-01 | 37.62 | 1915.64 |
| 2013-02-01 | 27.72 | 1943.36 |
| 2013-03-01 | 37.62 | 1980.98 |
| 2013-04-01 | 33.66 | 2014.64 |
| 2013-05-01 | 37.62 | 2052.26 |
| 2013-06-01 | 37.62 | 2089.88 |
| 2013-07-01 | 37.62 | 2127.50 |
| 2013-08-01 | 37.62 | 2165.12 |
| 2013-09-01 | 37.62 | 2202.74 |
| 2013-10-01 | 37.62 | 2240.36 |
| 2013-11-01 | 49.62 | 2289.98 |
| 2013-12-01 | 38.62 | 2328.60 |

### 12. Latest invoice of each customer

`12a` filters in an outer query, `12b` uses QUALIFY. Both return the same 59 rows.

| CustomerId | InvoiceId | InvoiceDate | Total |
| --- | --- | --- | --- |
| 1 | 382 | 2013-08-07 | 8.91 |
| 2 | 293 | 2012-07-13 | 0.99 |
| 3 | 391 | 2013-09-20 | 0.99 |
| 4 | 392 | 2013-10-03 | 1.98 |
| 5 | 361 | 2013-05-06 | 8.91 |
| 6 | 404 | 2013-11-13 | 25.86 |
| 7 | 370 | 2013-06-19 | 0.99 |
| 8 | 394 | 2013-10-04 | 3.96 |
| 9 | 340 | 2013-02-02 | 8.91 |
| 10 | 383 | 2013-08-12 | 13.86 |
| 11 | 349 | 2013-03-18 | 0.99 |
| 12 | 395 | 2013-10-05 | 5.94 |
| 13 | 319 | 2012-11-01 | 8.91 |
| 14 | 362 | 2013-05-11 | 13.86 |
| 15 | 328 | 2012-12-15 | 0.99 |
| 16 | 374 | 2013-07-04 | 5.94 |
| 17 | 298 | 2012-07-31 | 10.91 |
| 18 | 396 | 2013-10-08 | 8.91 |
| 19 | 307 | 2012-09-13 | 1.99 |
| 20 | 405 | 2013-11-21 | 0.99 |
| 21 | 406 | 2013-12-04 | 1.98 |
| 22 | 375 | 2013-07-07 | 8.91 |
| 23 | 407 | 2013-12-04 | 1.98 |
| 24 | 384 | 2013-08-20 | 0.99 |
| 25 | 408 | 2013-12-05 | 3.96 |
| 26 | 354 | 2013-04-05 | 8.91 |
| 27 | 397 | 2013-10-13 | 13.86 |
| 28 | 363 | 2013-05-19 | 0.99 |
| 29 | 409 | 2013-12-06 | 5.94 |
| 30 | 333 | 2013-01-02 | 8.91 |
| 31 | 376 | 2013-07-12 | 13.86 |
| 32 | 342 | 2013-02-15 | 0.99 |
| 33 | 388 | 2013-09-04 | 5.94 |
| 34 | 312 | 2012-10-01 | 10.91 |
| 35 | 410 | 2013-12-09 | 8.91 |
| 36 | 321 | 2012-11-14 | 0.99 |
| 37 | 367 | 2013-06-03 | 5.94 |
| 38 | 291 | 2012-06-30 | 8.91 |
| 39 | 389 | 2013-09-07 | 8.91 |
| 40 | 300 | 2012-08-13 | 0.99 |
| 41 | 398 | 2013-10-21 | 0.99 |
| 42 | 399 | 2013-11-03 | 1.98 |
| 43 | 368 | 2013-06-06 | 8.91 |
| 44 | 411 | 2013-12-14 | 13.86 |
| 45 | 377 | 2013-07-20 | 0.99 |
| 46 | 401 | 2013-11-04 | 3.96 |
| 47 | 347 | 2013-03-05 | 8.91 |
| 48 | 390 | 2013-09-12 | 13.86 |
| 49 | 356 | 2013-04-18 | 0.99 |
| 50 | 402 | 2013-11-05 | 5.94 |
| 51 | 326 | 2012-12-02 | 8.91 |
| 52 | 369 | 2013-06-11 | 13.86 |
| 53 | 335 | 2013-01-15 | 0.99 |
| 54 | 381 | 2013-08-04 | 5.94 |
| 55 | 305 | 2012-08-31 | 8.91 |
| 56 | 403 | 2013-11-08 | 8.91 |
| 57 | 314 | 2012-10-14 | 0.99 |
| 58 | 412 | 2013-12-22 | 1.99 |
| 59 | 284 | 2012-05-30 | 8.91 |

## Project 1 extras

### Question 5 with EXPLAIN ANALYZE

Join order, which differs from the order written in the query:

1. InvoiceLine joins Track: 2,240 rows.
2. DuckDB sums those rows per album before joining further: 2,240 rows become 304.
3. Separately, Album joins Artist: 347 rows.
4. The two results join on AlbumId: 304 rows.
5. A final group by artist gives 165 rows, and Top N keeps 5.

The most expensive step depends on the number of threads. Median share of the total step time
over 300 runs:

| Step | 14 threads (default) | 1 thread |
| --- | --- | --- |
| Final group by artist | 31% | 13% |
| Top N | 20% | 2% |
| Join InvoiceLine to Track | 16% | 28% |

With one thread, the most expensive step is the InvoiceLine to Track join, which handles the most
rows. With 14 threads it is the final group by, although it reads only 304 rows. The likely reason
is the cost of coordinating threads on so little data. The whole query takes a few milliseconds,
so single runs vary and none of this needs tuning.

The text plan shows 0µs for every step here; `EXPLAIN (ANALYZE, FORMAT json)` has the real timings.

### 13. Months where revenue fell

13 of the 59 months that have a month before them.

| invoice_month | revenue | previous_revenue | change |
| --- | --- | --- | --- |
| 2010-02-01 | 46.62 | 52.62 | -6.00 |
| 2010-03-01 | 44.62 | 46.62 | -2.00 |
| 2010-04-01 | 37.62 | 44.62 | -7.00 |
| 2010-09-01 | 36.63 | 37.62 | -0.99 |
| 2011-05-01 | 42.62 | 51.62 | -9.00 |
| 2011-07-01 | 37.62 | 50.62 | -13.00 |
| 2011-11-01 | 23.76 | 37.62 | -13.86 |
| 2012-09-01 | 46.71 | 47.62 | -0.91 |
| 2012-10-01 | 42.62 | 46.71 | -4.09 |
| 2012-11-01 | 37.62 | 42.62 | -5.00 |
| 2013-02-01 | 27.72 | 37.62 | -9.90 |
| 2013-04-01 | 33.66 | 37.62 | -3.96 |
| 2013-12-01 | 38.62 | 49.62 | -11.00 |

### 14. Best-selling track per genre

No track sold more than 2 units, so ties are the norm. The query shows the tied track with the
lowest TrackId, and `tied_tracks` says how many share first place. Only genres with 1 there have a
clear winner. Opera has no sales.

| genre | track | units | tied_tracks |
| --- | --- | --- | --- |
| Alternative | Say Hello 2 Heaven | 1 | 14 |
| Alternative & Punk | Bowels Of The Devil | 2 | 41 |
| Blues | When My Left Eye Jumps | 2 | 8 |
| Bossa Nova | Onde Anda Você | 2 | 1 |
| Classical | Scheherazade, Op. 35: I. The Sea and Sindbad's Ship | 2 | 5 |
| Comedy | Phyllis's Wedding | 2 | 1 |
| Drama | The Fix | 2 | 2 |
| Easy Listening | New York, New York | 1 | 10 |
| Electronica/Dance | Light Years | 2 | 1 |
| Heavy Metal | Wildest Dreams | 1 | 12 |
| Hip Hop/Rap | Rappers Reais | 2 | 2 |
| Jazz | Por Causa De Você | 2 | 12 |
| Latin | Meditação | 2 | 46 |
| Metal | Welcome Home (Sanitarium) | 2 | 33 |
| Pop | Give Peace a Chance | 2 | 2 |
| R&B/Soul | Hey America | 2 | 4 |
| Reggae | A Cor Do Sol | 2 | 2 |
| Rock | Balls to the Wall | 2 | 90 |
| Rock And Roll | Money | 1 | 6 |
| Sci Fi & Fantasy | Crossroads, Pt. 1 | 1 | 20 |
| Science Fiction | The Woman King | 2 | 1 |
| Soundtrack | Plot 180 | 2 | 1 |
| TV Shows | Walkabout | 2 | 4 |
| World | No Futuro | 1 | 13 |

## Project 1: questions

Answers marked *(AI draft)* were written by Claude in my style; the rest are mine.

### 1. What is the grain of Invoice and InvoiceLine, and of the result of question 5?

invoice is one row per invoice, invoiceline is one row per track sold on an invoice, q5 result is one row per artist *(AI draft)*

### 2. Why did the fan-out not produce an error?

the sql is valid, join repeats the invoice row for every line and sum adds whatever rows it gets. only checking against a known total (2,328.60) or count(*) vs count(distinct key) shows it *(AI draft)*

### 3. WHERE vs HAVING, and WHERE vs QUALIFY

where filters rows before grouping, having filters groups after aggregation. qualify filters after window functions are calculated, where runs before them so it cant see row_number *(AI draft)*

### 4. When would finding the artist through the album give the wrong artist?

on compilation albums. album belongs to one artist (like various artists) but each track has its own performer, model stores artist of the album not performer of the track *(AI draft)*

## Project 2: questions

### 1. What does idempotent mean, and how did you make this script idempotent?

it deletes the previous file and it replaces it with new data. If it fails, old one remains, it has also period defined which is loaded.

correction: it doesnt delete first, it writes to a temp file and renames it over the old one, and load_rates replaces raw.rates every run, so twice gives same as once *(AI draft)*

### 2. Why does the raw layer keep the duplicate dates?

unaltered state, fixing is done after

so raw shows what the source really sent and everything later can be rerun without calling the api again. duplicates removed in week 2 in one place with a test *(AI draft)*

### 3. Invoices start on 1 January 2009. Why does the range start in December 2008?

1 jan 2009 is a holiday, no ecb rate that day. first invoice needs the last rate before it which is 31 dec 2008 *(AI draft)*

### 4. What would change if the API offered only "latest rates" and no history?

couldnt reload or backfill the past, would have to call it every day and never miss one. raw files would be the only copy of history, a missed day is lost *(AI draft)*

### 5. Which parts of your script are tested, which are not, and why?

the test swaps sleep for a fake

tested: month list, file names, retry decision and waits, fetch with a fake session, saved responses in tests/fixtures. real api call is not tested, it would be slow, hit the rate limit and fail for reasons outside the code *(AI draft)*

## Project 3

### Proving a test works *(AI draft)*

I commented out the `qualify` line in `stg_rates`, so the 24 duplicate dates came back, and ran
`dbt build`:

- `unique_stg_rates_rate_date` failed with 24 rows, one per duplicate date.
- 14 nodes downstream were skipped: `int_invoice_rates`, `fct_invoice`, their tests, and the two
  revenue checks. dbt does not build on top of a failed test.
- Result: `PASS=50 WARN=0 ERROR=1 SKIP=14`.

After putting the line back, `dbt build` gave `PASS=65 ERROR=0`. The test is real: it fails when
the problem it guards against is there.

### P1 questions 4 to 6 on the marts

`sql/p3/` reruns them on `fct_invoice`, `fct_invoice_line` and `dim_track`. The numbers match P1:
revenue per year 449.46 / 481.45 / 469.58 / 477.53 / 450.58, top artist Iron Maiden 138.60, top
genre Rock 826.65. Revenue per year in euros: 323.43 / 362.16 / 336.32 / 371.79 / 339.83.

## V2-6 to V2-8 *(AI draft)*

### When is the parent-child form better, and when the flattened form?

parent-child is better for storing and changing the tree: one row per node, any depth, a move is one
changed parent_id, and the snapshot can track it. flattened is better for reading and reporting:
one column per level, so revenue by level 2 is a plain group by, no recursion. we keep parent-child
as the source (seed) and build the flattened form from it (dim_genre).

### Taxonomy totals

Every level of the taxonomy adds up to $2,328.60, as it was and restated. Level 2: Rock 1,361.25,
Latin & World 439.56, Screen 240.69, Jazz & Blues 139.59, Pop & Urban 106.92, Classical 40.59.

### Change drill: Science Fiction (18) + Sci Fi & Fantasy (20) → Science Fiction & Fantasy (201)

| Year | 18 + 20 as it was | 201 restated |
|---|---|---|
| 2010 | 13.93 | 13.93 |
| 2011 | 21.89 | 21.89 |
| 2012 | 13.93 | 13.93 |
| 2013 | 1.99 | 1.99 |

No sci-fi sales in 2009. The snapshot holds both versions of 18 and 20 (active, then retired) and
the new node 201.

## V2-4 and V2-5 *(AI draft)*

### What happened with MusicBrainz

most requests got 503 with retry-after 1 and x-ratelimit-zone: global, so the whole service was busy,
not us. waiting 1 s as told failed 8 times in a row, so the script now waits 5, 10, 20, 40, 60 s
after a 503. it keeps one file per artist and skips those on the next run, so every stopped run
kept its work and the next one went on from there.

### Entity resolution: why precision first

between jaro-winkler 0.88 and 0.95, 19 of the 20 pairs I read were different artists (Christopher
O'Riley vs Christopher Coe) or a combined credit vs one member (Berliner Philharmoniker & Hans Rosbaud
vs Berliner Philharmoniker). merging them would add one artist's revenue to another and nobody would
notice. a missed match only leaves a gap that review can close later.

### What the uniqueness test caught

the first build failed the test "one source ID, one canonical ID" with 2 rows: Spotify's "Santana" and
"R.E.M." appeared several times, because 9 Chinook Santana records (Santana Feat. ...) all matched it.
they all pointed at the same canonical artist, so it was duplicates, not a wrong merge: map_artist now
keeps one row per source record.

## Project 3: questions *(AI draft)*

Say each one back in your own words to close the tracker row.

### 1. Grain of fct_invoice

one row is one invoice. 412 rows, key invoice_id. revenue comes from total_usd here, never after a join to the lines.

### 2. Grain of fct_invoice_line

one row is one track on one invoice. 2,240 rows, key invoice_line_id. use it for anything about tracks: genre, artist.

### 3. Grain of dim_customer

one row is one version of one customer. 59 rows, 61 after the second load, key customer_key. customer_id is not unique any more, so join on is_current or on the date range.

### 4. Grain of dim_track

one row is one track, with its album, artist, genre and media type already joined. 3,503 rows, key track_id.

### 5. Grain of dim_date

one row is one calendar day from 2009 to 2013, whether anything was sold or not. 1,826 rows (5 x 365 + 29 Feb 2012), key date_day.

### 6. source() vs ref()

source() points at a table dbt did not build: raw, loaded by our scripts. ref() points at a model dbt builds. dbt reads the ref()s to know the build order, and source() lets it show where raw data comes in.

### 7. Views vs tables

a view is a saved query, nothing is stored, it runs again every time it is read. a table stores the result. staging is views because it is cheap and always up to date with raw; marts are tables because people query them a lot and they should be fast.
