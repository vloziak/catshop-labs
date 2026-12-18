import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import app as appmod


@pytest.fixture
def counter(tmp_path, monkeypatch):
    path = tmp_path / "visits.txt"
    monkeypatch.setattr(appmod, "COUNTER_FILE", path)
    monkeypatch.setattr(appmod, "DATABASE_URL", None)
    return path


@pytest.fixture
def client(counter):
    return appmod.app.test_client()
