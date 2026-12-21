"""Load every raw rates file into raw.rates in data/music.duckdb.

    python scripts/load_rates.py

raw.rates is replaced on each run and holds every row from every file,
unchanged: duplicate dates stay (they are removed in week 2, with a test).

Each row also gets technical columns, which say where it came from:
_source, _loaded_at, _file_name, _file_hash, _run_id.

raw.load_manifest gets one row per file per run (row count and status),
so you can see what each run loaded. It is a log: it grows, it is never replaced.
"""

import argparse
import hashlib
import logging
import sys
import uuid
from datetime import datetime, timezone
from pathlib import Path

import duckdb

sys.path.insert(0, str(Path(__file__).resolve().parent))
from rates_contract import ContractError, validate_rates  # noqa: E402

DEFAULT_RAW_DIR = Path("data/raw/rates")
DEFAULT_DB = Path("data/music.duckdb")
SOURCE = "frankfurter-v2/ecb"

log = logging.getLogger("load_rates")

CREATE_MANIFEST = """
CREATE TABLE IF NOT EXISTS raw.load_manifest (
    run_id     VARCHAR,
    table_name VARCHAR,
    file_name  VARCHAR,
    file_hash  VARCHAR,
    row_count  INTEGER,
    status     VARCHAR,   -- loaded or failed
    message    VARCHAR,
    loaded_at  TIMESTAMPTZ
)
"""

CREATE_RATES = """
CREATE OR REPLACE TABLE raw.rates (
    date        DATE,
    base        VARCHAR,
    quote       VARCHAR,
    rate        DOUBLE,
    _source     VARCHAR,
    _loaded_at  TIMESTAMPTZ,
    _file_name  VARCHAR,
    _file_hash  VARCHAR,
    _run_id     VARCHAR
)
"""


def sha256(content: bytes) -> str:
    return hashlib.sha256(content).hexdigest()


def load(raw_dir: Path, db_path: Path, run_id: str) -> int:
    """Load all files. Returns the number of rows in raw.rates.

    All files are read and checked first. If any file breaks the contract,
    raw.rates is left as it was and the failure is written to the manifest.
    """
    files = sorted(raw_dir.glob("*.json"))
    if not files:
        raise FileNotFoundError(f"no raw files in {raw_dir}")
    loaded_at = datetime.now(timezone.utc)  # a fact about this run, not a choice of what to load

    rows, manifest = [], []
    failure = None
    for path in files:
        content = path.read_bytes()
        file_hash = sha256(content)
        try:
            parsed = validate_rates(content, where=path.name)
        except ContractError as err:
            manifest.append((run_id, "raw.rates", path.name, file_hash, None, "failed", str(err), loaded_at))
            failure = err
            break
        rows += [
            (r.date, r.base, r.quote, r.rate, SOURCE, loaded_at, path.name, file_hash, run_id)
            for r in parsed
        ]
        manifest.append((run_id, "raw.rates", path.name, file_hash, len(parsed), "loaded", None, loaded_at))

    with duckdb.connect(str(db_path)) as con:
        con.execute("CREATE SCHEMA IF NOT EXISTS raw")
        con.execute(CREATE_MANIFEST)
        con.execute("BEGIN")
        if failure is None:
            con.execute(CREATE_RATES)
            con.executemany("INSERT INTO raw.rates VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)", rows)
            con.executemany("INSERT INTO raw.load_manifest VALUES (?, ?, ?, ?, ?, ?, ?, ?)", manifest)
        else:
            # Record only the failed file; earlier files were not loaded either.
            con.executemany("INSERT INTO raw.load_manifest VALUES (?, ?, ?, ?, ?, ?, ?, ?)", manifest[-1:])
        con.execute("COMMIT")

    if failure is not None:
        raise failure
    log.info("run %s: %d files, %d rows into raw.rates", run_id, len(files), len(rows))
    return len(rows)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--raw-dir", type=Path, default=DEFAULT_RAW_DIR, help=f"default {DEFAULT_RAW_DIR}")
    parser.add_argument("--db", type=Path, default=DEFAULT_DB, help=f"default {DEFAULT_DB}")
    parser.add_argument("--run-id", default=None, help="default: a new random id")
    args = parser.parse_args(argv)

    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    try:
        load(args.raw_dir, args.db, args.run_id or str(uuid.uuid4()))
    except (ContractError, FileNotFoundError) as err:
        log.error("%s", err)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
