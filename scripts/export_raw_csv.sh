#!/usr/bin/env bash
# P4 step 4: export the ten raw tables to CSV files for the Databricks load.
#
# The export comes from a clean raw layer: a throwaway DuckDB file built from the source files
# with the normal load scripts. So the files never contain the simulated customer changes
# (scripts/simulate_second_load.sql) that data/music.duckdb may hold, and data/music.duckdb
# itself is not touched.
#
# Run from the repository root:
#   bash scripts/export_raw_csv.sh
# Writes data/export/<Table>.csv (with a header). Safe to rerun: the files are replaced.
set -euo pipefail

out=data/export
clean="$out/clean.duckdb"
mkdir -p "$out"
rm -f "$clean" "$clean.wal"

duckdb -bail "$clean" < scripts/load_chinook.sql > /dev/null
.venv/bin/python scripts/load_rates.py --db "$clean" > /dev/null

# Business columns only: the technical columns (_source, _loaded_at, ...) describe the DuckDB
# load and are set again by the Databricks load. One exception: rates keeps _file_name, the
# monthly file each row came from, because stg_rates uses it to pick one row for the 24 dates
# that appear in two files.
duckdb -bail "$clean" <<SQL
COPY (SELECT * EXCLUDE (_source, _loaded_at, _file_name, _file_hash, _run_id) FROM raw.Album       ORDER BY 1) TO '$out/Album.csv'       (HEADER);
COPY (SELECT * EXCLUDE (_source, _loaded_at, _file_name, _file_hash, _run_id) FROM raw.Artist      ORDER BY 1) TO '$out/Artist.csv'      (HEADER);
COPY (SELECT * EXCLUDE (_source, _loaded_at, _file_name, _file_hash, _run_id) FROM raw.Customer    ORDER BY 1) TO '$out/Customer.csv'    (HEADER);
COPY (SELECT * EXCLUDE (_source, _loaded_at, _file_name, _file_hash, _run_id) FROM raw.Employee    ORDER BY 1) TO '$out/Employee.csv'    (HEADER);
COPY (SELECT * EXCLUDE (_source, _loaded_at, _file_name, _file_hash, _run_id) FROM raw.Genre       ORDER BY 1) TO '$out/Genre.csv'       (HEADER);
COPY (SELECT * EXCLUDE (_source, _loaded_at, _file_name, _file_hash, _run_id) FROM raw.Invoice     ORDER BY 1) TO '$out/Invoice.csv'     (HEADER);
COPY (SELECT * EXCLUDE (_source, _loaded_at, _file_name, _file_hash, _run_id) FROM raw.InvoiceLine ORDER BY 1) TO '$out/InvoiceLine.csv' (HEADER);
COPY (SELECT * EXCLUDE (_source, _loaded_at, _file_name, _file_hash, _run_id) FROM raw.MediaType   ORDER BY 1) TO '$out/MediaType.csv'   (HEADER);
COPY (SELECT * EXCLUDE (_source, _loaded_at, _file_name, _file_hash, _run_id) FROM raw.Track       ORDER BY 1) TO '$out/Track.csv'       (HEADER);
COPY (SELECT date, base, quote, rate, _file_name AS source_file FROM raw.rates ORDER BY date, _file_name) TO '$out/rates.csv' (HEADER);
SQL

rm -f "$clean" "$clean.wal"
for f in "$out"/*.csv; do printf '%-14s %6s rows\n' "$(basename "$f" .csv)" "$(($(wc -l < "$f") - 1))"; done
