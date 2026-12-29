#!/usr/bin/env bash
# P4 checkpoint 2: compare the marts on DuckDB and on Databricks. Exits 1 on any difference.
# Run from the repository root, after dbt build on both targets:
#   bash scripts/compare_targets.sh
# The Databricks side runs as the transformer: it owns the tables dbt built, and in Unity
# Catalog not even a workspace admin may read them without a grant.
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

sed -e 's/${MARTS}/analytics_marts/g' -e 's/${INTERMEDIATE}/analytics_intermediate/g' -e 's/;$//' \
    scripts/compare_targets.sql > "$work/duckdb.sql"
duckdb -readonly -noheader -list -separator ' | ' "${MUSIC_DB_PATH:-data/music.duckdb}" < "$work/duckdb.sql" \
    | grep ' | ' | sort > "$work/duckdb.txt"

.venv/bin/python scripts/databricks_sql.py scripts/compare_targets.sql --as transformer \
    --var "MARTS=workspace.music_marts" --var "INTERMEDIATE=workspace.music_intermediate" \
    | grep '^   .* | ' | grep -v '^   k | v$' | sed 's/^   //' | sort > "$work/databricks.txt"

if diff "$work/duckdb.txt" "$work/databricks.txt" > "$work/diff.txt"; then
  echo "IDENTICAL: $(wc -l < "$work/duckdb.txt" | tr -d ' ') checks on DuckDB and Databricks"
  cat "$work/duckdb.txt"
else
  echo "DIFFERENT (< DuckDB, > Databricks):"; cat "$work/diff.txt"; exit 1
fi
