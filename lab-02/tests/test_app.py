import app as appmod


def test_health_says_ok(client):
    r = client.get("/health")
    assert r.status_code == 200
    assert r.data == b"ok\n"


def test_ready_reports_the_file_store(client, counter):
    r = client.get("/ready")
    assert r.status_code == 200
    assert r.get_json() == {"ready": True, "store": f"file:{counter}"}


def test_ready_is_503_when_the_counter_dir_is_unusable(client, tmp_path, monkeypatch):
    blocker = tmp_path / "blocker"
    blocker.write_text("i am a file, not a directory")
    monkeypatch.setattr(appmod, "COUNTER_FILE", blocker / "visits.txt")

    r = client.get("/ready")
    assert r.status_code == 503
    body = r.get_json()
    assert body["ready"] is False
    assert body["error"]


def test_visits_counts_up_and_persists_to_the_file(client, counter):
    first = client.get("/visits")
    second = client.get("/visits")

    assert first.status_code == 200
    assert first.get_json() == {"visits": 1, "store": "file"}
    assert second.get_json() == {"visits": 2, "store": "file"}
    assert counter.read_text() == "2"


def test_visits_continues_from_an_existing_count(client, counter):
    counter.write_text("41")

    r = client.get("/visits")
    assert r.get_json()["visits"] == 42
    assert counter.read_text() == "42"


def test_visits_is_503_when_the_counter_is_corrupt(client, counter):
    counter.write_text("not a number")

    r = client.get("/visits")
    assert r.status_code == 503
    body = r.get_json()
    assert body["store"] == "file"
    assert body["error"]
