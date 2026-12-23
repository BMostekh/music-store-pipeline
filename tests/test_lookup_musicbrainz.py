"""Tests for scripts/lookup_musicbrainz.py. None of them calls the real API."""

import random
from datetime import datetime, timezone

import pytest

import lookup_musicbrainz as mb

NOW = datetime(2026, 12, 23, 12, 0, 0, tzinfo=timezone.utc)
BODY = b'{"created":"2026-12-23T12:00:00Z","count":1,"offset":0,"artists":[{"id":"x","name":"AC/DC","score":100}]}'


class FakeResponse:
    def __init__(self, status, content=b"", headers=None):
        self.status_code, self.content, self.headers = status, content, headers or {}


class FakeSession:
    """Answers with the given responses in order and records every call."""

    def __init__(self, responses):
        self.responses, self.calls = list(responses), []

    def get(self, url, params=None, timeout=None):
        self.calls.append(params)
        return self.responses.pop(0)


def options(sleeps):
    return {"sleep": sleeps.append, "clock": lambda: NOW, "rng": random.Random(1)}


def test_user_agent_names_app_version_and_contact():
    assert mb.user_agent("https://example.org/repo") == "music-store-pipeline/0.1 ( https://example.org/repo )"


def test_user_agent_refuses_an_email():
    with pytest.raises(ValueError, match="URL"):
        mb.user_agent("someone@example.org")


def test_search_query_escapes_quotes():
    assert mb.search_query('Guns N\' Roses "live"') == 'artist:"Guns N\' Roses \\"live\\""'


def test_fetch_returns_body_unchanged():
    session = FakeSession([FakeResponse(200, BODY)])
    assert mb.fetch_artist(session, "AC/DC", **options([])) == BODY
    assert session.calls[0]["query"] == 'artist:"AC/DC"'
    assert session.calls[0]["fmt"] == "json"


def test_503_means_slow_down_then_retry():
    sleeps = []
    session = FakeSession([FakeResponse(503, headers={"Retry-After": "1"}), FakeResponse(200, BODY)])
    assert mb.fetch_artist(session, "AC/DC", **options(sleeps)) == BODY
    assert sleeps == [5]  # longer than the 1 s the server suggests


def test_503_backs_off_longer_each_time():
    sleeps = []
    session = FakeSession([FakeResponse(503), FakeResponse(503), FakeResponse(503), FakeResponse(200, BODY)])
    mb.fetch_artist(session, "AC/DC", **options(sleeps))
    assert sleeps == [5, 10, 20]


def test_404_is_not_retried():
    session = FakeSession([FakeResponse(404)])
    with pytest.raises(mb.MusicBrainzError, match="1 tries"):
        mb.fetch_artist(session, "AC/DC", **options([]))
    assert len(session.calls) == 1


def test_lookup_paces_requests_and_saves_files(tmp_path):
    sleeps = []
    session = FakeSession([FakeResponse(200, BODY), FakeResponse(200, BODY)])
    done, skipped = mb.lookup_all([(1, "AC/DC"), (2, "Accept")], tmp_path, session, **options(sleeps))
    assert (done, skipped) == (2, 0)
    assert sleeps == [mb.SECONDS_BETWEEN_REQUESTS]  # a pause before the second request only
    assert (tmp_path / "artist_1.json").read_bytes() == BODY


def test_second_run_makes_no_calls(tmp_path):
    (tmp_path / "artist_1.json").write_bytes(BODY)
    (tmp_path / "artist_2.json").write_bytes(BODY)
    session = FakeSession([])  # any call would fail: there are no responses
    assert mb.lookup_all([(1, "AC/DC"), (2, "Accept")], tmp_path, session, **options([])) == (0, 2)
    assert session.calls == []


def test_crash_keeps_finished_files_and_resumes(tmp_path):
    session = FakeSession([FakeResponse(200, BODY), FakeResponse(404)])
    with pytest.raises(mb.MusicBrainzError):
        mb.lookup_all([(1, "AC/DC"), (2, "Accept")], tmp_path, session, **options([]))
    assert (tmp_path / "artist_1.json").exists()
    session = FakeSession([FakeResponse(200, BODY)])
    assert mb.lookup_all([(1, "AC/DC"), (2, "Accept")], tmp_path, session, **options([])) == (1, 1)
    assert len(session.calls) == 1
