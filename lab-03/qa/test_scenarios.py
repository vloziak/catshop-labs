import os

import requests

BASE = os.environ.get("QA_BASE_URL", "http://localhost:8080")
PARTNER = os.environ.get("QA_PROFILE", "") == "partner"

PRICE_BUDGET_S = 4


def test_ready_and_visits_agree_on_the_store():
    ready = requests.get(f"{BASE}/ready", timeout=5).json()
    visits = requests.get(f"{BASE}/visits", timeout=5).json()
    assert ready["store"] == visits["store"] == "postgres"


def test_counter_cannot_be_reset_with_delete():
    r = requests.delete(f"{BASE}/visits", timeout=5)
    assert r.status_code == 405


def test_price_answers_within_the_partner_timeout():
    r = requests.get(f"{BASE}/price/MK-II", timeout=10)
    assert r.elapsed.total_seconds() < PRICE_BUDGET_S
    assert r.status_code == (200 if PARTNER else 502)


def test_price_names_the_partner_url_it_called():
    body = requests.get(f"{BASE}/price/MK-II", timeout=10).json()
    assert body["source"] == "http://partner:8080/v1/catalog/MK-II"
    if PARTNER:
        assert (body["price"], body["currency"]) == ("1234.56", "UAH")
    else:
        assert body["error"] and body["detail"]
