"""Look up every Chinook artist in the MusicBrainz search API and keep the raw JSON.

One file per artist: data/raw/musicbrainz/artist_<ArtistId>.json, the response body unchanged.
Resumable: an artist whose file already exists is skipped, so a second run makes no calls.

Run from the repository root:
    .venv/bin/python scripts/lookup_musicbrainz.py --contact <your repository URL>

MusicBrainz rules (https://musicbrainz.org/doc/MusicBrainz_API/Rate_Limiting):
- about 1 request per second; above that every request gets 503, so 503 means "slow down";
- the User-Agent must name the application, a version and a contact. Use the repository URL,
  never a personal email. There is no default on purpose: you choose what is sent.
Only core data is kept in use later (names, MBIDs, scores), which is CC0.
"""

import argparse
import logging
import random
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

import duckdb
import requests

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ingest_rates import should_retry, wait_seconds, write_atomic  # noqa: E402

API_URL = "https://musicbrainz.org/ws/2/artist/"
APP = "music-store-pipeline/0.1"
DEFAULT_DB = Path("data/music.duckdb")
DEFAULT_RAW_DIR = Path("data/raw/musicbrainz")
REQUEST_TIMEOUT_SECONDS = 30
SECONDS_BETWEEN_REQUESTS = 1.5  # slower than the 1 per second limit: the limit is shared
MAX_TRIES = 8
SLOW_DOWN_SECONDS = 5  # after a 503: wait at least 5, 10, 20, ... s (capped at 60)
RESULTS_PER_ARTIST = 5

log = logging.getLogger("lookup_musicbrainz")


class MusicBrainzError(RuntimeError):
    """A lookup failed for good: the run stops, finished files stay."""


def user_agent(contact: str) -> str:
    if not contact.startswith(("http://", "https://")):
        raise ValueError("--contact must be a URL, such as your repository URL, not an email")
    return f"{APP} ( {contact} )"


def search_query(name: str) -> str:
    """A Lucene phrase query on the artist name. Quotes and backslashes are escaped."""
    escaped = name.replace("\\", "\\\\").replace('"', '\\"')
    return f'artist:"{escaped}"'


def file_path(raw_dir: Path, artist_id: int) -> Path:
    return raw_dir / f"artist_{artist_id}.json"


def fetch_artist(session, name: str, *, sleep=time.sleep, clock=lambda: datetime.now(timezone.utc),
                 rng: random.Random | None = None, max_tries: int = MAX_TRIES) -> bytes:
    """Search for one artist name. Returns the response body. Retries 503 and network errors."""
    rng = rng or random.Random()
    params = {"query": search_query(name), "limit": RESULTS_PER_ARTIST, "fmt": "json"}
    for attempt in range(1, max_tries + 1):
        status, retry_after, problem = None, None, None
        try:
            response = session.get(API_URL, params=params, timeout=REQUEST_TIMEOUT_SECONDS)
            status = response.status_code
            if status == 200:
                return response.content
            retry_after = response.headers.get("Retry-After")
            problem = f"HTTP {status}"
        except (requests.Timeout, requests.ConnectionError) as err:
            problem = type(err).__name__
        if not should_retry(status, attempt, max_tries):
            raise MusicBrainzError(f"{name!r}: giving up after {attempt} tries ({problem})")
        pause = wait_seconds(retry_after, attempt, clock(), rng)
        if status == 503:  # "slow down": its Retry-After of about 1 s is not enough, so back off for real
            pause = max(pause, min(60, SLOW_DOWN_SECONDS * 2 ** (attempt - 1)))
        log.warning("%r: %s, waiting %.1f s before try %d", name, problem, pause, attempt + 1)
        sleep(pause)
    raise MusicBrainzError(f"{name!r}: no tries left")  # not reached


def chinook_artists(db: Path) -> list[tuple[int, str]]:
    with duckdb.connect(str(db), read_only=True) as con:
        return con.execute("SELECT ArtistId, Name FROM raw.Artist ORDER BY ArtistId").fetchall()


def lookup_all(artists, raw_dir: Path, session, *, sleep=time.sleep, **fetch_options) -> tuple[int, int]:
    """Look up every artist without a file yet. Returns (looked up, skipped)."""
    done = skipped = 0
    for artist_id, name in artists:
        path = file_path(raw_dir, artist_id)
        if path.exists():
            skipped += 1
            continue
        if done:
            sleep(SECONDS_BETWEEN_REQUESTS)  # pace every request after the first
        body = fetch_artist(session, name, sleep=sleep, **fetch_options)
        write_atomic(path, body)
        done += 1
        log.info("%d %r: saved", artist_id, name)
    return done, skipped


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--contact", required=True, help="contact URL for the User-Agent, e.g. your repository URL")
    parser.add_argument("--db", type=Path, default=DEFAULT_DB, help=f"default {DEFAULT_DB}")
    parser.add_argument("--raw-dir", type=Path, default=DEFAULT_RAW_DIR, help=f"default {DEFAULT_RAW_DIR}")
    args = parser.parse_args(argv)
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")

    session = requests.Session()
    session.headers["User-Agent"] = user_agent(args.contact)
    session.headers["Accept"] = "application/json"
    try:
        done, skipped = lookup_all(chinook_artists(args.db), args.raw_dir, session)
    except MusicBrainzError as err:
        log.error("%s. Finished files are kept; run again to continue.", err)
        return 1
    log.info("%d looked up, %d skipped (already had a file)", done, skipped)
    return 0


if __name__ == "__main__":
    sys.exit(main())
