"""Download daily EUR->USD rates (ECB) from the Frankfurter API, one file per month.

    python scripts/ingest_rates.py 2008-12 2013-12

For each month it makes one request and writes the response, unchanged, to
data/raw/rates/YYYY-MM.json.

Safe to rerun (idempotent):
- each month has exactly one file, which a rerun replaces, never appends to;
- the file is written under a temporary name and renamed only when complete,
  so a crash never leaves a half-written file behind.

The period always comes from the arguments, never from today's date, so a
rerun next month loads exactly the same months.
"""

import argparse
import logging
import os
import random
import sys
import tempfile
import time
from datetime import date, datetime, timezone
from email.utils import parsedate_to_datetime
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).resolve().parent))
from rates_contract import validate_rates  # noqa: E402

# --- Settings: everything that could change lives here, not inside functions ---
API_URL = "https://api.frankfurter.dev/v2/rates"
PARAMS = {"base": "EUR", "quotes": "USD", "providers": "ecb"}
DEFAULT_RAW_DIR = Path("data/raw/rates")
USER_AGENT = "music-store-pipeline/0.1 (learning project)"
REQUEST_TIMEOUT_SECONDS = 30

MAX_TRIES = 6  # first try + 5 retries
RETRY_BUDGET_SECONDS = 300  # never spend more than this waiting for one month
BACKOFF_BASE_SECONDS = 2  # used only when the API gives no Retry-After
BACKOFF_CAP_SECONDS = 60
MIN_WAIT_SECONDS = 1  # never retry immediately, even if told "0"

# 429 = too many requests; 5xx = the server failed. Both can pass if we wait.
# Any other 4xx means our request is wrong: retrying would not help.
RETRYABLE_STATUS = {429, 500, 502, 503, 504}

log = logging.getLogger("ingest_rates")


class IngestError(RuntimeError):
    """A month could not be downloaded."""


# --- Pure functions: no network, no files. These are what the tests cover. ---


def parse_month(text: str) -> date:
    """'2009-01' -> date(2009, 1, 1)."""
    try:
        return datetime.strptime(text, "%Y-%m").date()
    except ValueError:
        raise argparse.ArgumentTypeError(f"month must look like YYYY-MM, got {text!r}")


def months_between(first: date, last: date) -> list[date]:
    """Every month from first to last, both included, as the first day of each."""
    if first > last:
        raise ValueError(f"first month {first:%Y-%m} is after last month {last:%Y-%m}")
    months = []
    year, month = first.year, first.month
    while (year, month) <= (last.year, last.month):
        months.append(date(year, month, 1))
        year, month = (year + 1, 1) if month == 12 else (year, month + 1)
    return months


def month_bounds(month: date) -> tuple[date, date]:
    """First and last day of the month."""
    following = date(month.year + 1, 1, 1) if month.month == 12 else date(month.year, month.month + 1, 1)
    return month, date.fromordinal(following.toordinal() - 1)


def file_path(raw_dir: Path, month: date) -> Path:
    """data/raw/rates/2009-01.json"""
    return raw_dir / f"{month:%Y-%m}.json"


def should_retry(status: int | None, attempt: int, max_tries: int = MAX_TRIES) -> bool:
    """Retry after a retryable status, or after a network error (status None),
    as long as tries are left. `attempt` counts from 1."""
    if attempt >= max_tries:
        return False
    return status is None or status in RETRYABLE_STATUS


def wait_seconds(retry_after: str | None, attempt: int, now: datetime, rng: random.Random) -> float:
    """How long to wait before the next try.

    Retry-After can be a number of seconds ("50") or an HTTP date
    ("Mon, 21 Dec 2026 12:00:00 GMT"). Without it, use exponential backoff
    with full jitter: a random wait between 0 and 2, 4, 8 ... seconds, so many
    clients that failed together do not all retry at the same moment.
    """
    if retry_after:
        value = retry_after.strip()
        try:
            seconds = float(value)
        except ValueError:
            try:
                seconds = (parsedate_to_datetime(value) - now).total_seconds()
            except (TypeError, ValueError):
                seconds = None
        if seconds is not None:
            return max(seconds, MIN_WAIT_SECONDS)
    ceiling = min(BACKOFF_CAP_SECONDS, BACKOFF_BASE_SECONDS * 2 ** (attempt - 1))
    return max(rng.uniform(0, ceiling), MIN_WAIT_SECONDS)


# --- Side effects: network and files ---


def fetch_month(
    session: requests.Session,
    month: date,
    *,
    sleep=time.sleep,
    clock=lambda: datetime.now(timezone.utc),
    rng: random.Random | None = None,
    max_tries: int = MAX_TRIES,
    budget_seconds: float = RETRY_BUDGET_SECONDS,
) -> tuple[bytes, int]:
    """Download one month. Returns the raw response body and the number of retries.

    sleep and clock are parameters so tests can run without real waiting.
    (clock is only used to read a Retry-After date; it never chooses what to load.)
    """
    rng = rng or random.Random()
    start, end = month_bounds(month)
    params = {**PARAMS, "from": start.isoformat(), "to": end.isoformat()}
    waited = 0.0

    for attempt in range(1, max_tries + 1):
        status, retry_after, problem = None, None, None
        try:
            response = session.get(API_URL, params=params, timeout=REQUEST_TIMEOUT_SECONDS)
            status = response.status_code
            if status == 200:
                return response.content, attempt - 1
            retry_after = response.headers.get("Retry-After")
            problem = f"HTTP {status}"
        except (requests.Timeout, requests.ConnectionError) as err:
            problem = type(err).__name__

        if not should_retry(status, attempt, max_tries):
            raise IngestError(f"{month:%Y-%m}: giving up after {attempt} tries ({problem})")

        pause = wait_seconds(retry_after, attempt, clock(), rng)
        if waited + pause > budget_seconds:
            raise IngestError(
                f"{month:%Y-%m}: giving up, the next wait ({pause:.0f} s) would pass "
                f"the retry budget of {budget_seconds:.0f} s ({problem})"
            )
        log.warning("%s: %s, waiting %.1f s before try %d", f"{month:%Y-%m}", problem, pause, attempt + 1)
        sleep(pause)
        waited += pause

    raise IngestError(f"{month:%Y-%m}: no tries left")  # not reached


def write_atomic(path: Path, content: bytes) -> None:
    """Write to a temporary file in the same folder, then rename it into place.

    A rename within one folder is atomic: readers see the old file or the new
    one, never half of one. If anything fails, the temporary file is removed.
    """
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(dir=path.parent, prefix=f".{path.name}.", suffix=".tmp")
    try:
        with os.fdopen(fd, "wb") as tmp:
            tmp.write(content)
            tmp.flush()
            os.fsync(tmp.fileno())
        os.replace(tmp_name, path)
    except BaseException:
        Path(tmp_name).unlink(missing_ok=True)
        raise


def ingest(first: date, last: date, raw_dir: Path, session: requests.Session, **fetch_options) -> int:
    """Download every month from first to last. Returns the number of files written."""
    months = months_between(first, last)
    for month in months:
        body, retries = fetch_month(session, month, **fetch_options)
        rows = validate_rates(body, where=f"{month:%Y-%m}")  # check before writing
        write_atomic(file_path(raw_dir, month), body)  # unchanged bytes
        log.info("%s: %d records, %d retries", f"{month:%Y-%m}", len(rows), retries)
    return len(months)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("first_month", type=parse_month, help="first month, YYYY-MM")
    parser.add_argument("last_month", type=parse_month, help="last month, YYYY-MM (included)")
    parser.add_argument("--raw-dir", type=Path, default=DEFAULT_RAW_DIR, help=f"default {DEFAULT_RAW_DIR}")
    args = parser.parse_args(argv)

    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    session = requests.Session()
    session.headers["User-Agent"] = USER_AGENT
    try:
        count = ingest(args.first_month, args.last_month, args.raw_dir, session)
    except Exception as err:  # one clear line instead of a traceback
        log.error("%s", err)
        return 1
    log.info("done: %d files in %s", count, args.raw_dir)
    return 0


if __name__ == "__main__":
    sys.exit(main())
