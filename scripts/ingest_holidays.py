"""Download public holidays per country and year from the Nager.Date API, unchanged.

One file per year and country: data/raw/holidays/<year>-<CC>.json, the response body as sent.
Rerunning replaces each file (written atomically), so a second run changes nothing.
The countries come from dbt/seeds/country_codes.csv: every country with holiday_source 'nager'.
Nager.Date has no data for India, so India is skipped on purpose (docs/sources/nager-date.md).

Run from the repository root (2008 is needed too: ISO week 1 of 2009 starts on 2008-12-29):
    .venv/bin/python scripts/ingest_holidays.py 2008 2013

Terms (https://date.nager.at): free for private and non-profit projects. No key, no sign-up.
"""

import argparse
import csv
import logging
import random
import sys
import time
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

import requests
from pydantic import BaseModel, ConfigDict, Field, TypeAdapter, ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ingest_rates import should_retry, wait_seconds, write_atomic  # noqa: E402

API_URL = "https://date.nager.at/api/v3/PublicHolidays/{year}/{country}"
USER_AGENT = "music-store-pipeline/0.1 (learning project)"
DEFAULT_RAW_DIR = Path("data/raw/holidays")
DEFAULT_COUNTRIES = Path("dbt/seeds/country_codes.csv")
REQUEST_TIMEOUT_SECONDS = 30
SECONDS_BETWEEN_REQUESTS = 0.5  # no published limit; stay polite
MAX_TRIES = 6
OBSERVED_SLACK = timedelta(days=7)

log = logging.getLogger("ingest_holidays")


class HolidayError(RuntimeError):
    """A download failed for good, or a response broke the contract: the run stops."""


class Holiday(BaseModel):
    """One holiday, as the API sends it. extra='forbid': a new field is a contract change too."""

    model_config = ConfigDict(extra="forbid")

    date: date
    localName: str
    name: str
    countryCode: str
    fixed: bool
    is_global: bool = Field(alias="global")  # "global" is a Python keyword
    counties: list[str] | None
    launchYear: int | None
    types: list[str]


_HOLIDAYS = TypeAdapter(list[Holiday])


def validate_holidays(payload: bytes | str, year: int, country: str) -> list[Holiday]:
    """Check one response against the contract: the shape, the country and the year."""
    where = f"{year}-{country}"
    try:
        rows = _HOLIDAYS.validate_json(payload)
    except ValidationError as err:
        first = err.errors()[0]
        field = ".".join(str(part) for part in first["loc"])
        raise HolidayError(
            f"{where}: response does not match the holidays contract ({first['msg']} at {field})"
        ) from err
    # An observed date can fall just outside the year: New Year's Day 2011 was a Saturday,
    # so the US list for 2011 has it on Friday 2010-12-31. Allow a week on either side.
    first, last = date(year, 1, 1) - OBSERVED_SLACK, date(year, 12, 31) + OBSERVED_SLACK
    for row in rows:
        if row.countryCode != country or not first <= row.date <= last:
            raise HolidayError(f"{where}: got a holiday for {row.countryCode} on {row.date}")
    if not rows:
        raise HolidayError(f"{where}: no holidays at all; is the country still covered?")
    return rows


def countries_from_seed(path: Path) -> list[str]:
    with path.open(newline="") as f:
        return [row["iso2"] for row in csv.DictReader(f) if row["holiday_source"] == "nager"]


def file_path(raw_dir: Path, year: int, country: str) -> Path:
    """data/raw/holidays/2009-DE.json"""
    return raw_dir / f"{year}-{country}.json"


def fetch(session, year: int, country: str, *, sleep=time.sleep,
          clock=lambda: datetime.now(timezone.utc), rng: random.Random | None = None,
          max_tries: int = MAX_TRIES) -> bytes:
    """Download one year for one country. Retries 429, 5xx and network errors; not 404."""
    rng = rng or random.Random()
    url = API_URL.format(year=year, country=country)
    for attempt in range(1, max_tries + 1):
        status, retry_after, problem = None, None, None
        try:
            response = session.get(url, timeout=REQUEST_TIMEOUT_SECONDS)
            status = response.status_code
            if status == 200:
                return response.content
            retry_after = response.headers.get("Retry-After")
            problem = f"HTTP {status}"
        except (requests.Timeout, requests.ConnectionError) as err:
            problem = type(err).__name__
        if not should_retry(status, attempt, max_tries):
            raise HolidayError(f"{year}-{country}: giving up after {attempt} tries ({problem})")
        pause = wait_seconds(retry_after, attempt, clock(), rng)
        log.warning("%d-%s: %s, waiting %.1f s before try %d", year, country, problem, pause, attempt + 1)
        sleep(pause)
    raise HolidayError(f"{year}-{country}: no tries left")  # not reached


def ingest(years, countries, raw_dir: Path, session, *, sleep=time.sleep, **fetch_options) -> int:
    """Download every (year, country). Returns the number of files written."""
    written = 0
    for year in years:
        for country in countries:
            if written:
                sleep(SECONDS_BETWEEN_REQUESTS)
            body = fetch(session, year, country, sleep=sleep, **fetch_options)
            rows = validate_holidays(body, year, country)  # check before writing
            write_atomic(file_path(raw_dir, year, country), body)  # unchanged bytes
            written += 1
            log.info("%d-%s: %d holidays", year, country, len(rows))
    return written


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("first_year", type=int)
    parser.add_argument("last_year", type=int)
    parser.add_argument("--countries", type=Path, default=DEFAULT_COUNTRIES, help=f"default {DEFAULT_COUNTRIES}")
    parser.add_argument("--raw-dir", type=Path, default=DEFAULT_RAW_DIR, help=f"default {DEFAULT_RAW_DIR}")
    args = parser.parse_args(argv)
    if args.first_year > args.last_year:
        parser.error("first_year is after last_year")
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")

    session = requests.Session()
    session.headers["User-Agent"] = USER_AGENT
    session.headers["Accept"] = "application/json"
    years = range(args.first_year, args.last_year + 1)
    try:
        written = ingest(years, countries_from_seed(args.countries), args.raw_dir, session)
    except HolidayError as err:
        log.error("%s", err)
        return 1
    log.info("%d files written", written)
    return 0


if __name__ == "__main__":
    sys.exit(main())
