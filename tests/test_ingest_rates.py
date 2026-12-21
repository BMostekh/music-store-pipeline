"""Tests for scripts/ingest_rates.py. None of them calls the real API."""

import random
from datetime import date, datetime, timezone
from pathlib import Path

import pytest
import requests

import ingest_rates as ing
from conftest import FIXTURES
from rates_contract import ContractError, validate_rates

NOW = datetime(2026, 12, 21, 12, 0, 0, tzinfo=timezone.utc)
JAN_2009 = (FIXTURES / "rates_2009-01.json").read_bytes()


# --- list of months, month bounds, file name ---


def test_months_between_crosses_a_year():
    assert ing.months_between(date(2008, 12, 1), date(2009, 2, 1)) == [
        date(2008, 12, 1),
        date(2009, 1, 1),
        date(2009, 2, 1),
    ]


def test_months_between_full_range_is_61_months():
    assert len(ing.months_between(date(2008, 12, 1), date(2013, 12, 1))) == 61


def test_months_between_one_month():
    assert ing.months_between(date(2009, 1, 1), date(2009, 1, 1)) == [date(2009, 1, 1)]


def test_months_between_rejects_reversed_range():
    with pytest.raises(ValueError, match="after"):
        ing.months_between(date(2009, 2, 1), date(2009, 1, 1))


@pytest.mark.parametrize(
    "month, last_day",
    [(date(2009, 1, 1), date(2009, 1, 31)), (date(2012, 2, 1), date(2012, 2, 29)), (date(2008, 12, 1), date(2008, 12, 31))],
)
def test_month_bounds(month, last_day):
    assert ing.month_bounds(month) == (month, last_day)


def test_file_name():
    assert ing.file_path(Path("data/raw/rates"), date(2009, 1, 1)) == Path("data/raw/rates/2009-01.json")


def test_parse_month_rejects_bad_text():
    with pytest.raises(Exception, match="YYYY-MM"):
        ing.parse_month("2009/01")


# --- the retry decision ---


@pytest.mark.parametrize("status", [429, 500, 502, 503, 504, None])
def test_retries_rate_limit_server_errors_and_network_errors(status):
    assert ing.should_retry(status, attempt=1, max_tries=3)


@pytest.mark.parametrize("status", [400, 401, 403, 404, 422])
def test_never_retries_other_client_errors(status):
    assert not ing.should_retry(status, attempt=1, max_tries=3)


def test_stops_when_no_tries_are_left():
    assert not ing.should_retry(429, attempt=3, max_tries=3)


def test_wait_uses_retry_after_seconds():
    assert ing.wait_seconds("50", attempt=1, now=NOW, rng=random.Random(0)) == 50


def test_wait_uses_retry_after_http_date():
    assert ing.wait_seconds("Mon, 21 Dec 2026 12:00:30 GMT", attempt=1, now=NOW, rng=random.Random(0)) == 30


def test_wait_never_zero_even_if_told_so():
    assert ing.wait_seconds("0", attempt=1, now=NOW, rng=random.Random(0)) == ing.MIN_WAIT_SECONDS


def test_wait_without_retry_after_is_jittered_backoff_under_the_ceiling():
    rng = random.Random(0)
    waits = [ing.wait_seconds(None, attempt=3, now=NOW, rng=rng) for _ in range(200)]
    assert all(ing.MIN_WAIT_SECONDS <= w <= 8 for w in waits)  # attempt 3: ceiling 2 * 2**2
    assert len(set(waits)) > 1  # jitter: not all the same


# --- fetch_month with a fake session: no network ---


class FakeResponse:
    def __init__(self, status, content=b"", headers=None):
        self.status_code = status
        self.content = content
        self.headers = headers or {}


class FakeSession:
    """Returns the given responses (or raises the given errors) in order."""

    def __init__(self, *outcomes):
        self.outcomes = list(outcomes)
        self.calls = []

    def get(self, url, params, timeout):
        self.calls.append(params)
        outcome = self.outcomes.pop(0)
        if isinstance(outcome, Exception):
            raise outcome
        return outcome


def fetch(session, **options):
    sleeps = []
    body, retries = ing.fetch_month(
        session, date(2009, 1, 1), sleep=sleeps.append, clock=lambda: NOW, rng=random.Random(0), **options
    )
    return body, retries, sleeps


def test_fetch_asks_for_the_whole_month_from_the_ecb():
    session = FakeSession(FakeResponse(200, JAN_2009))
    fetch(session)
    assert session.calls == [
        {"base": "EUR", "quotes": "USD", "providers": "ecb", "from": "2009-01-01", "to": "2009-01-31"}
    ]


def test_fetch_waits_for_retry_after_then_succeeds():
    session = FakeSession(FakeResponse(429, headers={"Retry-After": "50"}), FakeResponse(200, JAN_2009))
    body, retries, sleeps = fetch(session)
    assert body == JAN_2009
    assert retries == 1
    assert sleeps == [50]


def test_fetch_retries_a_timeout():
    session = FakeSession(requests.Timeout(), FakeResponse(200, JAN_2009))
    _, retries, sleeps = fetch(session)
    assert retries == 1 and len(sleeps) == 1


def test_fetch_gives_up_with_a_clear_error():
    session = FakeSession(*[FakeResponse(503) for _ in range(3)])
    with pytest.raises(ing.IngestError, match=r"2009-01: giving up after 3 tries \(HTTP 503\)"):
        fetch(session, max_tries=3)
    assert len(session.calls) == 3


def test_fetch_does_not_retry_a_bad_request():
    session = FakeSession(FakeResponse(404))
    with pytest.raises(ing.IngestError, match="after 1 tries"):
        fetch(session)
    assert len(session.calls) == 1


def test_fetch_respects_the_retry_budget():
    session = FakeSession(FakeResponse(429, headers={"Retry-After": "400"}))
    with pytest.raises(ing.IngestError, match="retry budget"):
        fetch(session, budget_seconds=300)


# --- the saved response and the contract ---


def test_saved_response_matches_the_contract():
    rows = validate_rates(JAN_2009, where="2009-01")
    assert len(rows) == 22  # 21 ECB days in January 2009 + 31 December 2008
    assert rows[0].date == date(2008, 12, 31)
    assert rows[1].date == date(2009, 1, 2) and rows[1].rate == 1.3866


def test_renamed_field_stops_with_a_clear_error():
    renamed = (FIXTURES / "rates_2009-01_renamed_field.json").read_bytes()
    with pytest.raises(ContractError, match=r"2009-01: response does not match the rates contract .*Has the API changed\?"):
        validate_rates(renamed, where="2009-01")


def test_wrong_currency_is_rejected():
    with pytest.raises(ContractError, match="expected EUR->USD"):
        validate_rates(b'[{"date":"2009-01-02","base":"EUR","quote":"GBP","rate":0.95}]', where="x")


# --- files: atomic write and rerun ---


def test_ingest_writes_unchanged_files_and_a_rerun_gives_the_same(tmp_path):
    for _ in range(2):  # run twice
        session = FakeSession(FakeResponse(200, JAN_2009))
        assert ing.ingest(date(2009, 1, 1), date(2009, 1, 1), tmp_path, session) == 1
    assert [p.name for p in tmp_path.iterdir()] == ["2009-01.json"]
    assert (tmp_path / "2009-01.json").read_bytes() == JAN_2009


def test_ingest_writes_nothing_when_the_contract_fails(tmp_path):
    renamed = (FIXTURES / "rates_2009-01_renamed_field.json").read_bytes()
    with pytest.raises(ContractError):
        ing.ingest(date(2009, 1, 1), date(2009, 1, 1), tmp_path, FakeSession(FakeResponse(200, renamed)))
    assert list(tmp_path.iterdir()) == []


def test_failed_write_leaves_no_temporary_file(tmp_path, monkeypatch):
    def broken_replace(src, dst):
        raise OSError("disk full")

    monkeypatch.setattr(ing.os, "replace", broken_replace)
    with pytest.raises(OSError):
        ing.write_atomic(tmp_path / "2009-01.json", JAN_2009)
    assert list(tmp_path.iterdir()) == []
