{#-
  Store the result of every check (dbt test) in <schema>_audit.check_results, one row per
  check per run, so that quality over time can be queried. Runs at the end of every
  dbt build or dbt test (on-run-end in dbt_project.yml); the table only grows.

  severity_level, what happens when the check finds rows:
    block       the run stops for everything downstream (dbt severity error, the default)
    quarantine  bad rows were moved to a qrt_ table and the good rows went on; the check counts them
    warn        the run finishes with a warning (dbt severity warn)
  check_kind: completeness, consistency, referential_integrity or semantic. Taken from the
  check's meta, or from the kind of generic test; singular tests default to consistency.
-#}
{% macro log_check_results(results) %}
  {% if execute %}
    {% set kind_by_test = {
        'not_null': 'completeness',
        'relationships': 'referential_integrity',
        'unique': 'consistency',
        'unique_combination_of_columns': 'consistency',
        'accepted_values': 'semantic'} %}
    {% set rows = [] %}
    {% for res in results if res.node.resource_type == 'test' %}
      {% set node = res.node %}
      {% set meta = node.config.meta or {} %}
      {% set test_name = node.test_metadata.name if node.test_metadata else '' %}
      {% set kind = meta.get('check_kind') or kind_by_test.get(test_name, 'consistency') %}
      {% set level = meta.get('severity_level') or ('warn' if (node.config.severity | lower) == 'warn' else 'block') %}
      {% set models = [] %}
      {% for n in node.depends_on.nodes if n.split('.')[0] in ['model', 'seed', 'snapshot', 'source'] %}
        {% do models.append(n.split('.')[2:] | join('.')) %}
      {% endfor %}
      {% set message = (res.message or '') | string | replace("'", "''") %}
      {% if target.type == 'databricks' %}{% set message = message | replace("\\", "\\\\") %}{% endif %}
      {% do rows.append(
          "('" ~ invocation_id ~ "', cast('" ~ run_started_at.isoformat() ~ "' as " ~ timestamp_tz_type() ~ "), '"
          ~ node.name ~ "', '" ~ (models | join(', ')) ~ "', '" ~ kind ~ "', '" ~ level ~ "', '"
          ~ res.status ~ "', " ~ (res.failures if res.failures is not none else 'null') ~ ", '"
          ~ message[:500] ~ "')") %}
    {% endfor %}
    {% if rows %}
      {% set audit = target.schema ~ '_audit' %}
      {# On Databricks the schema comes from scripts/databricks_setup.sql: dbt may not create schemas. #}
      {% if not adapter.check_schema_exists(target.database, audit) %}
        {% do run_query('create schema if not exists ' ~ audit) %}
      {% endif %}
      {% do run_query(
          'create table if not exists ' ~ audit ~ '.check_results ('
          ~ 'run_id string, checked_at ' ~ timestamp_tz_type() ~ ', check_name string, models string, '
          ~ 'check_kind string, severity_level string, status string, rows_failed integer, '
          ~ 'message string)') %}
      {% do run_query('insert into ' ~ audit ~ '.check_results values ' ~ (rows | join(',\n'))) %}
      {{ log('check_results: ' ~ rows | length ~ ' checks stored in ' ~ audit ~ '.check_results', info=true) }}
    {% endif %}
  {% endif %}
{% endmacro %}
