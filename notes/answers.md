# Answers

## Project 1

Queries are in `sql/p1/`. Build the database first, from the repository root:
`duckdb -bail data/music.duckdb < scripts/load_chinook.sql`.

This Chinook release dates invoices 2021 to 2025. Older releases have the same invoices dated
2009 to 2013, so years in questions 4, 11 and 12 are 12 higher than results based on those.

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
| Playlist | 18 |
| PlaylistTrack | 8715 |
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
| 2021 | 449.46 |
| 2022 | 481.45 |
| 2023 | 469.58 |
| 2024 | 477.53 |
| 2025 | 450.58 |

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
| 2021-01-01 | 35.64 | 35.64 |
| 2021-02-01 | 37.62 | 73.26 |
| 2021-03-01 | 37.62 | 110.88 |
| 2021-04-01 | 37.62 | 148.50 |
| 2021-05-01 | 37.62 | 186.12 |
| 2021-06-01 | 37.62 | 223.74 |
| 2021-07-01 | 37.62 | 261.36 |
| 2021-08-01 | 37.62 | 298.98 |
| 2021-09-01 | 37.62 | 336.60 |
| 2021-10-01 | 37.62 | 374.22 |
| 2021-11-01 | 37.62 | 411.84 |
| 2021-12-01 | 37.62 | 449.46 |
| 2022-01-01 | 52.62 | 502.08 |
| 2022-02-01 | 46.62 | 548.70 |
| 2022-03-01 | 44.62 | 593.32 |
| 2022-04-01 | 37.62 | 630.94 |
| 2022-05-01 | 37.62 | 668.56 |
| 2022-06-01 | 37.62 | 706.18 |
| 2022-07-01 | 37.62 | 743.80 |
| 2022-08-01 | 37.62 | 781.42 |
| 2022-09-01 | 36.63 | 818.05 |
| 2022-10-01 | 37.62 | 855.67 |
| 2022-11-01 | 37.62 | 893.29 |
| 2022-12-01 | 37.62 | 930.91 |
| 2023-01-01 | 37.62 | 968.53 |
| 2023-02-01 | 37.62 | 1006.15 |
| 2023-03-01 | 37.62 | 1043.77 |
| 2023-04-01 | 51.62 | 1095.39 |
| 2023-05-01 | 42.62 | 1138.01 |
| 2023-06-01 | 50.62 | 1188.63 |
| 2023-07-01 | 37.62 | 1226.25 |
| 2023-08-01 | 37.62 | 1263.87 |
| 2023-09-01 | 37.62 | 1301.49 |
| 2023-10-01 | 37.62 | 1339.11 |
| 2023-11-01 | 23.76 | 1362.87 |
| 2023-12-01 | 37.62 | 1400.49 |
| 2024-01-01 | 37.62 | 1438.11 |
| 2024-02-01 | 37.62 | 1475.73 |
| 2024-03-01 | 37.62 | 1513.35 |
| 2024-04-01 | 37.62 | 1550.97 |
| 2024-05-01 | 37.62 | 1588.59 |
| 2024-06-01 | 37.62 | 1626.21 |
| 2024-07-01 | 39.62 | 1665.83 |
| 2024-08-01 | 47.62 | 1713.45 |
| 2024-09-01 | 46.71 | 1760.16 |
| 2024-10-01 | 42.62 | 1802.78 |
| 2024-11-01 | 37.62 | 1840.40 |
| 2024-12-01 | 37.62 | 1878.02 |
| 2025-01-01 | 37.62 | 1915.64 |
| 2025-02-01 | 27.72 | 1943.36 |
| 2025-03-01 | 37.62 | 1980.98 |
| 2025-04-01 | 33.66 | 2014.64 |
| 2025-05-01 | 37.62 | 2052.26 |
| 2025-06-01 | 37.62 | 2089.88 |
| 2025-07-01 | 37.62 | 2127.50 |
| 2025-08-01 | 37.62 | 2165.12 |
| 2025-09-01 | 37.62 | 2202.74 |
| 2025-10-01 | 37.62 | 2240.36 |
| 2025-11-01 | 49.62 | 2289.98 |
| 2025-12-01 | 38.62 | 2328.60 |

### 12. Latest invoice of each customer

`12a` filters in an outer query, `12b` uses QUALIFY. Both return the same 59 rows.

| CustomerId | InvoiceId | InvoiceDate | Total |
| --- | --- | --- | --- |
| 1 | 382 | 2025-08-07 | 8.91 |
| 2 | 293 | 2024-07-13 | 0.99 |
| 3 | 391 | 2025-09-20 | 0.99 |
| 4 | 392 | 2025-10-03 | 1.98 |
| 5 | 361 | 2025-05-06 | 8.91 |
| 6 | 404 | 2025-11-13 | 25.86 |
| 7 | 370 | 2025-06-19 | 0.99 |
| 8 | 394 | 2025-10-04 | 3.96 |
| 9 | 340 | 2025-02-02 | 8.91 |
| 10 | 383 | 2025-08-12 | 13.86 |
| 11 | 349 | 2025-03-18 | 0.99 |
| 12 | 395 | 2025-10-05 | 5.94 |
| 13 | 319 | 2024-11-01 | 8.91 |
| 14 | 362 | 2025-05-11 | 13.86 |
| 15 | 328 | 2024-12-15 | 0.99 |
| 16 | 374 | 2025-07-04 | 5.94 |
| 17 | 298 | 2024-07-31 | 10.91 |
| 18 | 396 | 2025-10-08 | 8.91 |
| 19 | 307 | 2024-09-13 | 1.99 |
| 20 | 405 | 2025-11-21 | 0.99 |
| 21 | 406 | 2025-12-04 | 1.98 |
| 22 | 375 | 2025-07-07 | 8.91 |
| 23 | 407 | 2025-12-04 | 1.98 |
| 24 | 384 | 2025-08-20 | 0.99 |
| 25 | 408 | 2025-12-05 | 3.96 |
| 26 | 354 | 2025-04-05 | 8.91 |
| 27 | 397 | 2025-10-13 | 13.86 |
| 28 | 363 | 2025-05-19 | 0.99 |
| 29 | 409 | 2025-12-06 | 5.94 |
| 30 | 333 | 2025-01-02 | 8.91 |
| 31 | 376 | 2025-07-12 | 13.86 |
| 32 | 342 | 2025-02-15 | 0.99 |
| 33 | 388 | 2025-09-04 | 5.94 |
| 34 | 312 | 2024-10-01 | 10.91 |
| 35 | 410 | 2025-12-09 | 8.91 |
| 36 | 321 | 2024-11-14 | 0.99 |
| 37 | 367 | 2025-06-03 | 5.94 |
| 38 | 291 | 2024-06-30 | 8.91 |
| 39 | 389 | 2025-09-07 | 8.91 |
| 40 | 300 | 2024-08-13 | 0.99 |
| 41 | 398 | 2025-10-21 | 0.99 |
| 42 | 399 | 2025-11-03 | 1.98 |
| 43 | 368 | 2025-06-06 | 8.91 |
| 44 | 411 | 2025-12-14 | 13.86 |
| 45 | 377 | 2025-07-20 | 0.99 |
| 46 | 401 | 2025-11-04 | 3.96 |
| 47 | 347 | 2025-03-05 | 8.91 |
| 48 | 390 | 2025-09-12 | 13.86 |
| 49 | 356 | 2025-04-18 | 0.99 |
| 50 | 402 | 2025-11-05 | 5.94 |
| 51 | 326 | 2024-12-02 | 8.91 |
| 52 | 369 | 2025-06-11 | 13.86 |
| 53 | 335 | 2025-01-15 | 0.99 |
| 54 | 381 | 2025-08-04 | 5.94 |
| 55 | 305 | 2024-08-31 | 8.91 |
| 56 | 403 | 2025-11-08 | 8.91 |
| 57 | 314 | 2024-10-14 | 0.99 |
| 58 | 412 | 2025-12-22 | 1.99 |
| 59 | 284 | 2024-05-30 | 8.91 |
