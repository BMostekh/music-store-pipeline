{#- The row rules for raw Spotify tracks. Returns the first rule a row breaks, or NULL.
    Used by stg_spotify_tracks (keeps NULL) and qrt_spotify_tracks (keeps the rest). -#}
{% macro spotify_row_problem() -%}
    case
        when track_id is null then 'no track_id'
        when artists is null or track_name is null or album_name is null then 'missing artist, album or track name'
        when try_cast(duration_ms as integer) is null or try_cast(duration_ms as integer) <= 0 then 'duration not positive'
        when try_cast(popularity as integer) is null or try_cast(popularity as integer) not between 0 and 100 then 'popularity outside 0 to 100'
    end
{%- endmacro %}
