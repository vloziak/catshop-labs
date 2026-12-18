import json
from pathlib import Path

import pytest
import requests

import app as appmod

STUB = json.loads(
    (Path(__file__).resolve().parent.parent / "partner/mappings/catalog.json").read_text()
)["response"]


def partner_answers(status, body=None):
    r = requests.Response()
    r.status_code = status
    r._content = json.dumps(body or {}).encode()
    r.headers["Content-Type"] = "application/json"
    return r


@pytest.fixture
def partner(monkeypatch):
    calls = []

    def install(answer):
        def fake_get(url, timeout):
            calls.append({"url": url, "timeout": timeout})
            if isinstance(answer, Exception):
                raise answer
            return answer

        monkeypatch.setattr(appmod.requests, "get", fake_get)
        return calls

    return install


def test_price_returns_the_partner_price(client, partner):
    calls = partner(partner_answers(STUB["status"], STUB["jsonBody"]))

    r = client.get("/price/MK-II")

    assert r.status_code == 200
    assert r.get_json() == {
        "sku": "MK-II",
        "price": "1234.56",
        "currency": "UAH",
        "source": f"{appmod.PARTNER_URL}/v1/catalog/MK-II",
    }
    assert calls == [{"url": f"{appmod.PARTNER_URL}/v1/catalog/MK-II", "timeout": appmod.PARTNER_TIMEOUT}]


def test_price_is_502_when_the_partner_errors(client, partner):
    partner(partner_answers(500, {"error": "boom"}))

    r = client.get("/price/MK-II")

    assert r.status_code == 502
    assert r.get_json()["error"] == "HTTPError"


def test_price_is_502_when_the_partner_times_out(client, partner):
    partner(requests.exceptions.ReadTimeout("partner too slow"))

    r = client.get("/price/MK-II")

    assert r.status_code == 502
    body = r.get_json()
    assert body["error"] == "ReadTimeout"
    assert body["sku"] == "MK-II"
