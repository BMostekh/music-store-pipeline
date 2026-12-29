"""Run a SQL file on the Databricks SQL warehouse, statement by statement (P4).

Run from the repository root:
  .venv/bin/python scripts/databricks_sql.py scripts/databricks_load.sql
  .venv/bin/python scripts/databricks_sql.py FILE --as transformer
  .venv/bin/python scripts/databricks_sql.py FILE --upload data/export

--as me (default) logs in with your CLI profile (DATABRICKS_CONFIG_PROFILE, from
`databricks auth login`). --as transformer logs in as the music-transformer service principal
with the client ID and secret in .env. Nothing secret is printed.

${NAME} in the file is replaced by a value from .env, the environment or --var NAME=VALUE,
and ${RUN_ID} by a new id for this run. --upload DIR first copies every CSV file in DIR to the
landing volume. Statements end with a semicolon at the end of a line. The run stops at the
first statement that fails, and the script exits with 1.
"""

from __future__ import annotations

import argparse
import os
import re
import sys
import time
import uuid
from pathlib import Path

from databricks.sdk import WorkspaceClient
from databricks.sdk.service.sql import StatementState

ENV_FILE = Path(".env")
DEFAULTS = {
    "MUSIC_RAW_CATALOG": "workspace",
    "MUSIC_RAW_SCHEMA": "music_raw",
    "MUSIC_ANALYTICS_CATALOG": "workspace",
    "MUSIC_ANALYTICS_SCHEMA": "music",
}


def read_env_file(path: Path = ENV_FILE) -> dict[str, str]:
    """KEY=VALUE lines of .env; blank lines and # comments are skipped."""
    values: dict[str, str] = {}
    if path.exists():
        for line in path.read_text().splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                key, value = line.split("=", 1)
                values[key.strip()] = value.strip().strip('"').strip("'")
    return values


def settings(extra: dict[str, str]) -> dict[str, str]:
    """Defaults, then .env, then the environment, then --var: the later one wins."""
    values = dict(DEFAULTS)
    values.update(read_env_file())
    values.update({k: v for k, v in os.environ.items() if k in values or k.startswith(("MUSIC_", "DATABRICKS_"))})
    values.update(extra)
    return values


def substitute(sql: str, values: dict[str, str]) -> str:
    def replace(match: re.Match) -> str:
        name = match.group(1)
        if name not in values:
            raise SystemExit(f"${{{name}}} is used in the SQL but has no value (.env, environment or --var)")
        return values[name]

    return re.sub(r"\$\{([A-Z_][A-Z0-9_]*)\}", replace, sql)


def split_statements(sql: str) -> list[str]:
    """Split on a semicolon at the end of a line; drop comment-only lines."""
    lines = [line for line in sql.splitlines() if not line.strip().startswith("--")]
    parts = re.split(r";[ \t]*(?:\n|$)", "\n".join(lines))
    return [part.strip() for part in parts if part.strip()]


def client(identity: str, values: dict[str, str]) -> WorkspaceClient:
    if identity == "me":
        return WorkspaceClient(profile=os.environ.get("DATABRICKS_CONFIG_PROFILE", "workspace"))
    prefix = f"MUSIC_{identity.upper()}"
    missing = [k for k in ("DATABRICKS_HOST", f"{prefix}_CLIENT_ID", f"{prefix}_CLIENT_SECRET") if not values.get(k)]
    if missing:
        raise SystemExit(f"missing in .env: {', '.join(missing)} (run scripts/databricks_setup.sh first)")
    return WorkspaceClient(
        host=values["DATABRICKS_HOST"],
        client_id=values[f"{prefix}_CLIENT_ID"],
        client_secret=values[f"{prefix}_CLIENT_SECRET"],
        auth_type="oauth-m2m",
    )


def upload(w: WorkspaceClient, directory: Path, values: dict[str, str]) -> None:
    volume = f"/Volumes/{values['MUSIC_RAW_CATALOG']}/{values['MUSIC_RAW_SCHEMA']}/landing"
    files = sorted(directory.glob("*.csv"))
    if not files:
        raise SystemExit(f"no CSV files in {directory}")
    for path in files:
        with path.open("rb") as handle:
            w.files.upload(f"{volume}/{path.name}", handle, overwrite=True)
        print(f"uploaded {path.name} -> {volume}/")


def run(w: WorkspaceClient, warehouse_id: str, statement: str) -> None:
    response = w.statement_execution.execute_statement(
        statement=statement, warehouse_id=warehouse_id, wait_timeout="50s"
    )
    while response.status.state in (StatementState.PENDING, StatementState.RUNNING):
        time.sleep(2)
        response = w.statement_execution.get_statement(response.statement_id)
    first_line = statement.splitlines()[0][:100]
    if response.status.state != StatementState.SUCCEEDED:
        error = response.status.error.message if response.status.error else response.status.state
        print(f"FAILED: {first_line}\n{error}", file=sys.stderr)
        raise SystemExit(1)
    print(f"ok: {first_line}")
    result = response.result
    if response.manifest and response.manifest.schema and result and result.data_array:
        names = [c.name for c in response.manifest.schema.columns]
        print("   " + " | ".join(names))
        for row in result.data_array[:50]:
            print("   " + " | ".join("" if v is None else str(v) for v in row))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("sql_file", type=Path)
    parser.add_argument("--as", dest="identity", choices=["me", "transformer"], default="me")
    parser.add_argument("--var", action="append", default=[], help="NAME=VALUE, may be repeated")
    parser.add_argument("--upload", type=Path, help="copy the CSV files in this folder to the landing volume first")
    args = parser.parse_args()

    extra = dict(item.split("=", 1) for item in args.var)
    extra.setdefault("RUN_ID", str(uuid.uuid4()))
    values = settings(extra)
    if not values.get("DATABRICKS_WAREHOUSE_ID"):
        raise SystemExit("DATABRICKS_WAREHOUSE_ID is not set (.env)")

    statements = split_statements(substitute(args.sql_file.read_text(), values))
    w = client(args.identity, values)
    if args.upload:
        upload(w, args.upload, values)
    for statement in statements:
        run(w, values["DATABRICKS_WAREHOUSE_ID"], statement)
    print(f"{len(statements)} statements, run {values['RUN_ID']}")


if __name__ == "__main__":
    main()
