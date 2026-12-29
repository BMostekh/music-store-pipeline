#!/usr/bin/env bash
# P4 steps 2 and 3: set up Databricks for the music store. Run it yourself, once, from the
# repository root (auto mode does not let Claude create secrets or grants):
#   bash scripts/databricks_setup.sh
#
# 1. writes the connection settings to .env (gitignored): host, warehouse, catalog and schemas
# 2. creates the service principal music-transformer, if it does not exist, with SQL access
# 3. gives it an OAuth secret, written straight into .env and never printed. Skipped when
#    .env already has one, so a rerun does not pile up secrets
# 4. runs scripts/databricks_setup.sql as you: schemas, the landing volume and the grants
# 5. lets the transformer use the Starter Warehouse
# Safe to run twice.
set -euo pipefail

profile="${DATABRICKS_CONFIG_PROFILE:-workspace}"
warehouse_name="${DATABRICKS_WAREHOUSE_NAME:-Serverless Starter Warehouse}"
sp_name="music-transformer"
py=.venv/bin/python

touch .env
chmod 600 .env

# Set KEY=VALUE in .env, keeping every other line. The value comes on stdin, so a secret never
# appears in the process list or the terminal.
set_env() {
  "$py" -I -c '
import sys, pathlib
key, value = sys.argv[1], sys.stdin.read().strip()
path = pathlib.Path(".env")
lines = [l for l in path.read_text().splitlines() if not l.startswith(key + "=")]
path.write_text("\n".join(lines + [key + "=" + value]) + "\n")
' "$1"
}
has_env() { grep -q "^$1=." .env; }

# 1. Connection settings (not secret, but kept out of the repository all the same).
# The warehouse is found by name, so its ID never has to be written in the repository.
warehouse_id=$(databricks warehouses list -o json | "$py" -I -c '
import json, sys
ids = [w["id"] for w in json.load(sys.stdin) if w["name"] == sys.argv[1]]
if not ids: sys.exit("no warehouse named " + repr(sys.argv[1]) + " (set DATABRICKS_WAREHOUSE_NAME)")
print(ids[0])' "$warehouse_name")
host=$("$py" -I -c '
import configparser, os, sys
c = configparser.ConfigParser(); c.read(os.path.expanduser("~/.databrickscfg"))
print(c[sys.argv[1]]["host"].rstrip("/"))' "$profile")
printf '%s' "$host" | set_env DATABRICKS_HOST
printf '%s' "$warehouse_id" | set_env DATABRICKS_WAREHOUSE_ID
printf '/sql/1.0/warehouses/%s' "$warehouse_id" | set_env DATABRICKS_HTTP_PATH
for kv in MUSIC_RAW_CATALOG=workspace MUSIC_RAW_SCHEMA=music_raw \
          MUSIC_ANALYTICS_CATALOG=workspace MUSIC_ANALYTICS_SCHEMA=music; do
  has_env "${kv%%=*}" || printf '%s' "${kv#*=}" | set_env "${kv%%=*}"
done
echo "1. .env has the connection settings"

# 2. The service principal.
sp_json=$(databricks service-principals list --filter "displayName eq \"$sp_name\"" -o json)
if [ "$(printf '%s' "$sp_json" | "$py" -I -c 'import json,sys; print(len(json.load(sys.stdin) or []))')" = "0" ]; then
  databricks service-principals create --json "{
    \"displayName\": \"$sp_name\",
    \"active\": true,
    \"entitlements\": [{\"value\": \"databricks-sql-access\"}]
  }" -o json > /dev/null
  sp_json=$(databricks service-principals list --filter "displayName eq \"$sp_name\"" -o json)
  echo "2. created service principal $sp_name"
else
  echo "2. service principal $sp_name exists"
fi
sp_id=$(printf '%s' "$sp_json" | "$py" -I -c 'import json,sys; print(json.load(sys.stdin)[0]["id"])')
app_id=$(printf '%s' "$sp_json" | "$py" -I -c 'import json,sys; print(json.load(sys.stdin)[0]["applicationId"])')
printf '%s' "$app_id" | set_env MUSIC_TRANSFORMER_CLIENT_ID

# 3. Its OAuth secret: from the API straight into .env.
if has_env MUSIC_TRANSFORMER_CLIENT_SECRET; then
  echo "3. .env already has a secret for $sp_name (delete that line to get a new one)"
else
  databricks service-principal-secrets-proxy create "$sp_id" -o json \
    | "$py" -I -c 'import json,sys; print(json.load(sys.stdin)["secret"])' \
    | set_env MUSIC_TRANSFORMER_CLIENT_SECRET
  echo "3. new OAuth secret for $sp_name written to .env"
fi

# 4. Schemas, volume and grants, as you.
echo "4. running scripts/databricks_setup.sql"
"$py" scripts/databricks_sql.py scripts/databricks_setup.sql --var "TRANSFORMER_APP_ID=$app_id"

# 5. The warehouse. update-permissions adds to the list; it does not replace it.
databricks warehouses update-permissions "$warehouse_id" --json "{
  \"access_control_list\": [{\"service_principal_name\": \"$app_id\", \"permission_level\": \"CAN_USE\"}]
}" > /dev/null
echo "5. $sp_name may use warehouse $warehouse_id"
echo "Done. Nothing secret was printed; the secret is in .env only."
