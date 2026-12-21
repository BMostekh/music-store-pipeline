# Source model

The source is the Chinook SQLite database, release 1.4.5: a digital music store with 11 tables.
`scripts/load_chinook.sql` copies the 9 tables the questions use into schema `raw` of
`data/music.duckdb`, unchanged except that money columns become `DECIMAL(10,2)`.
Playlist and PlaylistTrack are not loaded; they are listed below only to describe the source.
Every raw table also has the technical columns `_source`, `_loaded_at`, `_file_name`, `_file_hash`
and `_run_id` (see `docs/naming.md`); they are left out of the diagram.
DuckDB does not keep the primary and foreign keys;
the relationships below come from the SQLite schema.

```mermaid
erDiagram
    Artist ||--o{ Album : "has"
    Album |o--o{ Track : "contains"
    Genre |o--o{ Track : "classifies"
    MediaType ||--o{ Track : "is the format of"
    Playlist ||--o{ PlaylistTrack : "lists"
    Track ||--o{ PlaylistTrack : "appears in"
    Track ||--o{ InvoiceLine : "is sold in"
    Invoice ||--o{ InvoiceLine : "has"
    Customer ||--o{ Invoice : "receives"
    Employee |o--o{ Customer : "supports"
    Employee |o--o{ Employee : "manages"
```

## Tables

| Table | One row is | Primary key | Foreign keys | Rows |
| --- | --- | --- | --- | --- |
| Artist | an artist | ArtistId | | 275 |
| Album | an album | AlbumId | ArtistId → Artist | 347 |
| Track | a track | TrackId | AlbumId → Album (nullable), GenreId → Genre (nullable), MediaTypeId → MediaType | 3,503 |
| Genre | a genre | GenreId | | 25 |
| MediaType | a file format | MediaTypeId | | 5 |
| Playlist (not loaded) | a playlist | PlaylistId | | 18 |
| PlaylistTrack (not loaded) | a track in a playlist | PlaylistId + TrackId | PlaylistId → Playlist, TrackId → Track | 8,715 |
| Employee | an employee | EmployeeId | ReportsTo → Employee (nullable) | 8 |
| Customer | a customer | CustomerId | SupportRepId → Employee (nullable) | 59 |
| Invoice | an invoice | InvoiceId | CustomerId → Customer | 412 |
| InvoiceLine | a track on an invoice | InvoiceLineId | InvoiceId → Invoice, TrackId → Track | 2,240 |

## Things to know before querying

- **Revenue has two grains.** `Invoice.Total` is per invoice; `UnitPrice * Quantity` is per
  invoice line. Both add up to 2,328.60. Use the lines when grouping by track, album, artist
  or genre.
- **Fan-out.** Joining Invoice to InvoiceLine repeats each invoice once per line, so
  `sum(Invoice.Total)` after that join gives 20,848.62.
- **Two prices.** `InvoiceLine.UnitPrice` is the price charged. `Track.UnitPrice` is the list price.
- **Invoice dates run from 2009-01-01 to 2013-12-22** (release 1.4.5). Newer Chinook releases
  contain the same invoices dated 2021 to 2025, which would not line up with the 2008 to 2013 rates.
