select
    TrackId                           as track_id,
    Name                              as track_name,
    AlbumId                           as album_id,
    MediaTypeId                       as media_type_id,
    GenreId                           as genre_id,
    Composer                          as composer,
    Milliseconds                      as milliseconds,
    cast(UnitPrice as decimal(10, 2)) as list_price_usd
from {{ source('raw', 'Track') }}
