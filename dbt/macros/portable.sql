{#-
  SQL that differs between DuckDB and Databricks (P4). Each macro writes the same logic in
  the dialect of the current target, so a model runs unchanged on both. Only differences
  that a model actually needs are here; everything else is written in SQL both understand
  (date_trunc, qualify, group by all, filter (where ...), array_append, cast ... as string).
-#}

{# A one-element array: DuckDB [x], Databricks array(x). #}
{% macro array_of(value) -%}
  {%- if target.type == 'databricks' -%} array({{ value }}) {%- else -%} [{{ value }}] {%- endif -%}
{%- endmacro %}

{# The element at a 1-based position: DuckDB arr[i], Databricks element_at(arr, i). #}
{% macro array_at(arr, position) -%}
  {%- if target.type == 'databricks' -%} element_at({{ arr }}, {{ position }})
  {%- else -%} {{ arr }}[{{ position }}] {%- endif -%}
{%- endmacro %}

{# Number of elements: DuckDB len(), Databricks size(). #}
{% macro array_len(arr) -%}
  {%- if target.type == 'databricks' -%} size({{ arr }}) {%- else -%} len({{ arr }}) {%- endif -%}
{%- endmacro %}

{# ISO day of the week, Monday = 1 to Sunday = 7. #}
{% macro iso_day_of_week(day) -%}
  {%- if target.type == 'databricks' -%} extract(dayofweek_iso from {{ day }})
  {%- else -%} extract(isodow from {{ day }}) {%- endif -%}
{%- endmacro %}

{#
  Accents removed. DuckDB has strip_accents(); Databricks has no such function, so translate()
  maps each accented letter to its plain one. The list covers the Latin letters with accents
  that occur in the sources (Chinook artist names use é ü í ä ô á ç ã ö); extend it when a new
  source brings others. Used on lower-case text only.
#}
{% macro strip_accents(text) -%}
  {%- if target.type == 'databricks' -%}
    translate({{ text }}, 'àáâãäåçèéêëìíîïñòóôõöøùúûüýÿ', 'aaaaaaceeeeiiiinoooooouuuuyy')
  {%- else -%} strip_accents({{ text }}) {%- endif -%}
{%- endmacro %}

{#
  Replace every match of a regular expression. DuckDB replaces only the first match unless
  told 'g'; Databricks always replaces all, and its fourth argument is a position, not a flag.
  The pattern is written once, as a plain string: on Databricks it becomes a raw literal r'...'
  so a backslash (\s) reaches the regex engine unchanged.
#}
{% macro regex_replace_all(text, pattern, replacement) -%}
  {%- if target.type == 'databricks' -%} regexp_replace({{ text }}, r'{{ pattern }}', '{{ replacement }}')
  {%- else -%} regexp_replace({{ text }}, '{{ pattern }}', '{{ replacement }}', 'g') {%- endif -%}
{%- endmacro %}

{# Replace the first match only (both engines agree when the pattern can match once). #}
{% macro regex_replace_once(text, pattern, replacement) -%}
  {%- if target.type == 'databricks' -%} regexp_replace({{ text }}, r'{{ pattern }}', '{{ replacement }}')
  {%- else -%} regexp_replace({{ text }}, '{{ pattern }}', '{{ replacement }}') {%- endif -%}
{%- endmacro %}

{# Types for tables that a macro creates itself (not models: dbt infers those). #}
{% macro timestamp_tz_type() -%}
  {%- if target.type == 'databricks' -%} timestamp {%- else -%} timestamptz {%- endif -%}
{%- endmacro %}
