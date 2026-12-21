# Source: Chinook music store

| | |
| --- | --- |
| What | Sample database of a digital music store: customers, invoices, tracks, albums, artists, genres, employees |
| Owner | lerocha/chinook-database on GitHub (open source). Owner here: repository owner |
| Version | Release **1.4.5**, file `Chinook_Sqlite.sqlite`, SHA-256 `bdf635be…e4a61a` (full hash in `_file_hash`) |
| Format | SQLite file, read with DuckDB's sqlite extension |
| Loaded by | `scripts/load_chinook.sql` into `raw.<Table>` (9 tables; Playlist and PlaylistTrack left out) |
| Refresh | Static. Reload only to rebuild the database |
| Time zone | None. `InvoiceDate` is a date with a 00:00 time and no time zone |
| Currency | US dollars |

## Grain and keys

| Table | One row is | Key |
| --- | --- | --- |
| Invoice | an invoice | InvoiceId |
| InvoiceLine | one track sold on an invoice | InvoiceLineId |
| Customer | a customer | CustomerId |
| Track | a track | TrackId |
| Album, Artist, Genre, MediaType, Employee | one of each | their Id |

Relationships: `docs/source-model.md`. Checks: `scripts/profile_raw.sql`.

## Known problems

- **Use release 1.4.5.** Newer releases date the same invoices 2021 to 2025, which do not match
  the 2008 to 2013 exchange rates.
- Money arrives as floating point; the load casts it to `DECIMAL(10,2)`.
- Keys and foreign keys are not copied into DuckDB; `profile_raw.sql` checks them instead.
- An album has one artist, so compilation tracks show the album's artist, not the performer.
- 118 invoices fall on a weekend, when the ECB publishes no rate (solved in week 2).
