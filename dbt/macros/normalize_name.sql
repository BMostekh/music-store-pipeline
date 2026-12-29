{#
  One rule for comparing artist names across sources (docs/entity-resolution.md):
  1. lower case, accents removed (Antônio -> antonio)
  2. a featured artist is dropped: everything from " feat", " feat.", " ft.", " featuring"
  3. "&" becomes "and"
  4. any other punctuation becomes a space (AC/DC -> ac dc), then spaces are collapsed
  5. a leading "the " is dropped (The Doors -> doors)
  Written with the macros in portable.sql, so it gives the same result on DuckDB and Databricks.
#}
{% macro normalize_name(column) %}
{%- set step1 = regex_replace_once(strip_accents("lower(" ~ column ~ ")"), '\\s+(feat\\.?|ft\\.|featuring)\\s.*$', '') -%}
{%- set step2 = "replace(" ~ step1 ~ ", '&', ' and ')" -%}
{%- set step3 = regex_replace_all(regex_replace_all(step2, '[^a-z0-9 ]', ' '), '\\s+', ' ') -%}
{{ regex_replace_once("trim(" ~ step3 ~ ")", '^the ', '') }}
{% endmacro %}
