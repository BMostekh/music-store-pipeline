"""Tests for scripts/load_rates.py, on a temporary database. No network."""

import shutil

import duckdb
import pytest

import load_rates
from conftest import FIXTURES
from rates_contract import ContractError


@pytest.fixture
def raw_dir(tmp_path):
    folder = tmp_path / "rates"
    folder.mkdir()
    shutil.copy(FIXTURES / "rates_2009-01.json", folder / "2009-01.json")
    return folder


def query(db, sql):
    with duckdb.connect(str(db)) as con:
        return con.execute(sql).fetchall()


def test_load_keeps_every_row_with_technical_columns(raw_dir, tmp_path):
    db = tmp_path / "test.duckdb"
    assert load_rates.load(raw_dir, db, run_id="run-1") == 22
    assert query(db, "SELECT count(*), count(DISTINCT date) FROM raw.rates") == [(22, 22)]
    assert query(db, "SELECT DISTINCT _source, _file_name, _run_id FROM raw.rates") == [
        ("frankfurter-v2/ecb", "2009-01.json", "run-1")
    ]
    assert query(db, "SELECT count(*) FROM raw.rates WHERE _file_hash IS NULL OR _loaded_at IS NULL") == [(0,)]


def test_rerun_replaces_the_table_and_adds_to_the_manifest(raw_dir, tmp_path):
    db = tmp_path / "test.duckdb"
    load_rates.load(raw_dir, db, run_id="run-1")
    load_rates.load(raw_dir, db, run_id="run-2")
    assert query(db, "SELECT count(*), any_value(_run_id) FROM raw.rates") == [(22, "run-2")]
    assert query(db, "SELECT run_id, file_name, row_count, status FROM raw.load_manifest ORDER BY run_id") == [
        ("run-1", "2009-01.json", 22, "loaded"),
        ("run-2", "2009-01.json", 22, "loaded"),
    ]


def test_broken_file_leaves_raw_rates_untouched(raw_dir, tmp_path):
    db = tmp_path / "test.duckdb"
    load_rates.load(raw_dir, db, run_id="run-1")
    shutil.copy(FIXTURES / "rates_2009-01_renamed_field.json", raw_dir / "2009-02.json")

    with pytest.raises(ContractError, match="2009-02.json"):
        load_rates.load(raw_dir, db, run_id="run-2")

    assert query(db, "SELECT count(*), any_value(_run_id) FROM raw.rates") == [(22, "run-1")]
    assert query(db, "SELECT file_name, status FROM raw.load_manifest WHERE run_id = 'run-2'") == [
        ("2009-02.json", "failed")
    ]
