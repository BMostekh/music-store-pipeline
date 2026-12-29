"""Tests for scripts/ingest_holidays.py. None of them calls the real API."""

import json
import random
from datetime import datetime, timezone

import pytest

import ingest_holidays as h
from conftest import FIXTURES

NOW = datetime(2026, 12, 28, 12, 0, 0, tzinfo=timezone.utc)
BODY = (FIXTURES / "holidays_2009-DE.json").read_bytes()


class FakeResponse:
    def __init__(self, status, content=b"", headers=None):
        self.status_code, self.content, self.headers = status, content, headers or {}


class FakeSession:
    """Answers with the given responses in order and records every URL asked for."""

    def __init__(self, responses):
        self.responses, self.urls = list(responses), []

    def get(self, url, timeout=None):
        self.urls.append(url)
        return self.responses.pop(0)


def options(sleeps):
    return {"sleep": sleeps.append, "clock": lambda: NOW, "rng": random.Random(1)}


def test_fixture_matches_the_contract():
    rows = h.validate_holidays(BODY, 2009, "DE")
    assert len(rows) == 17
    assert sum(r.is_global for r in rows) == 9  # the rest hold in some states only


def test_a_renamed_field_breaks_the_contract():
    payload = json.loads(BODY)
    payload[0]["holidayName"] = payload[0].pop("name")
    with pytest.raises(h.HolidayError, match="2009-DE.*contract"):
        h.validate_holidays(json.dumps(payload), 2009, "DE")


def test_a_holiday_for_another_country_or_year_is_refused():
    with pytest.raises(h.HolidayError, match="DE on 2009"):
        h.validate_holidays(BODY, 2009, "AT")
    with pytest.raises(h.HolidayError, match="2009-01-01"):
        h.validate_holidays(BODY, 2011, "DE")


def test_an_observed_date_just_outside_the_year_is_allowed():
    payload = json.loads(BODY)
    payload[0]["date"] = "2008-12-31"  # like New Year's Day 2011, observed on 2010-12-31 in the US
    assert h.validate_holidays(json.dumps(payload), 2009, "DE")[0].date.isoformat() == "2008-12-31"


def test_an_empty_answer_is_refused():
    with pytest.raises(h.HolidayError, match="no holidays"):
        h.validate_holidays(b"[]", 2009, "DE")


def test_countries_come_from_the_seed_without_india():
    countries = h.countries_from_seed(h.DEFAULT_COUNTRIES)
    assert len(countries) == 23
    assert "IN" not in countries and "US" in countries


def test_429_is_retried_with_retry_after_then_succeeds():
    session = FakeSession([FakeResponse(429, headers={"Retry-After": "3"}), FakeResponse(200, BODY)])
    sleeps = []
    assert h.fetch(session, 2009, "DE", **options(sleeps)) == BODY
    assert sleeps == [3.0]
    assert session.urls[0].endswith("/PublicHolidays/2009/DE")


def test_404_is_not_retried():
    session = FakeSession([FakeResponse(404)])
    sleeps = []
    with pytest.raises(h.HolidayError, match="1 tries.*404"):
        h.fetch(session, 2009, "IN", **options(sleeps))
    assert sleeps == []


def test_ingest_writes_one_file_per_year_and_country_and_paces_requests(tmp_path):
    session = FakeSession([FakeResponse(200, BODY)])
    sleeps = []
    assert h.ingest([2009], ["DE"], tmp_path, session, **options(sleeps)) == 1
    assert (tmp_path / "2009-DE.json").read_bytes() == BODY  # unchanged bytes
    assert sleeps == []  # no pause before the first request


def test_a_rerun_replaces_the_file_with_the_same_bytes(tmp_path):
    for _ in range(2):
        h.ingest([2009], ["DE"], tmp_path, FakeSession([FakeResponse(200, BODY)]), **options([]))
    assert [p.name for p in tmp_path.iterdir()] == ["2009-DE.json"]


def test_a_broken_response_writes_nothing(tmp_path):
    with pytest.raises(h.HolidayError):
        h.ingest([2009], ["AT"], tmp_path, FakeSession([FakeResponse(200, BODY)]), **options([]))
    assert list(tmp_path.iterdir()) == []
