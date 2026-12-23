{#
  One rule for comparing artist names across sources (docs/entity-resolution.md):
  1. lower case, accents removed (Antônio -> antonio)
  2. a featured artist is dropped: everything from " feat", " feat.", " ft.", " featuring"
  3. "&" becomes "and"
  4. any other punctuation becomes a space (AC/DC -> ac dc), then spaces are collapsed
  5. a leading "the " is dropped (The Doors -> doors)
#}
{% macro normalize_name(column) %}
regexp_replace(
    trim(regexp_replace(
        regexp_replace(
            replace(
                regexp_replace(lower(strip_accents({{ column }})), '\s+(feat\.?|ft\.|featuring)\s.*$', ''),
                '&', ' and '),
            '[^a-z0-9 ]', ' ', 'g'),
        '\s+', ' ', 'g')),
    '^the ', '')
{% endmacro %}
