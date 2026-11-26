import base64

import pytest
from fastapi.testclient import TestClient

from app.embeddings import HashingEmbedder
from app.main import create_app
from tests.conftest import final, rec, tool_call


@pytest.fixture
def make_client(settings, fake_tmdb, scripted):
    def make(*responses, **overrides):
        s = settings.__class__(**{**settings.__dict__, **overrides})
        app = create_app(s, llm=scripted(*responses), tmdb=fake_tmdb, embedder=HashingEmbedder())
        return TestClient(app)

    return make


def auth(pw: str) -> dict:
    return {"Authorization": "Basic " + base64.b64encode(f"admin:{pw}".encode()).decode()}


def test_chat_sets_anonymous_cookie_and_returns_cards(make_client):
    client = make_client(tool_call("search_movies", {"query": "space"}), final("Enjoy", [rec(1)]))
    r = client.post("/api/chat", json={"message": "space films", "client_date": "2026-11-26"})
    assert r.status_code == 200, r.text
    body = r.json()
    assert client.cookies.get("ct_uid")
    assert body["tools_used"] == ["search_movies"]
    card = body["recommendations"][0]
    assert card["tmdb_id"] == 1 and card["poster_url"].endswith("/w342/p1.jpg") and card["rec_id"] > 0


def test_feedback_and_delete_my_data(make_client):
    client = make_client(
        tool_call("search_movies", {"query": "space"}),
        final("ok", [rec(1)]),
        tool_call("log_watched", {"movie_id": 2}),
        final("logged"),
    )
    body = client.post("/api/chat", json={"message": "space films"}).json()
    rec_id = body["recommendations"][0]["rec_id"]
    assert client.post("/api/feedback", json={"rec_id": rec_id, "value": 1}).json()["ok"]
    client.post("/api/chat", json={"message": "I watched Star Signal"})
    assert client.get("/api/me").json()["watch_history"][0]["tmdb_id"] == 2
    deleted = client.delete("/api/me").json()["deleted"]
    assert deleted["users"] == 1 and deleted["watch_history"] == 1 and deleted["messages"] == 4
    assert deleted["recommendations"] == 1 and deleted["tool_calls"] == 2
    assert client.get("/api/me").json()["watch_history"] == []


def test_feedback_for_someone_elses_recommendation_is_404(make_client):
    client = make_client(tool_call("search_movies", {"query": "space"}), final("x", [rec(1)]))
    rec_id = client.post("/api/chat", json={"message": "hi"}).json()["recommendations"][0]["rec_id"]
    client.cookies.clear()
    assert client.post("/api/feedback", json={"rec_id": rec_id, "value": 1}).status_code == 404


def test_admin_requires_password_and_reports_stats(make_client):
    client = make_client(tool_call("search_movies", {"query": "space"}), final("x", [rec(1)]))
    rec_id = client.post("/api/chat", json={"message": "hi"}).json()["recommendations"][0]["rec_id"]
    client.post("/api/feedback", json={"rec_id": rec_id, "value": 1})
    assert client.get("/admin/stats.json").status_code == 401
    assert client.get("/admin/stats.json", headers=auth("wrong")).status_code == 401
    stats = client.get("/admin/stats.json", headers=auth("s3cret")).json()
    assert stats["users_total"] == 1 and stats["daily_active_users"] == 1 and stats["weekly_active_users"] == 1
    assert stats["thumbs_up_rate"] == 1.0 and stats["turns_7d"] == 1 and stats["latency_ms_avg_7d"] is not None
    assert stats["tools_7d"][0]["name"] == "search_movies"
    page = client.get("/admin/stats", headers=auth("s3cret"))
    assert page.status_code == 200 and "Thumbs-up rate" in page.text


def test_per_user_rate_limit(make_client):
    client = make_client(final("a"), final("b"), rate_limit_per_minute=1)
    assert client.post("/api/chat", json={"message": "hi"}).status_code == 200
    r = client.post("/api/chat", json={"message": "again"})
    assert r.status_code == 429 and int(r.headers["Retry-After"]) > 0


def test_daily_llm_cap(make_client):
    client = make_client(final("a"), daily_llm_call_cap=0)
    r = client.post("/api/chat", json={"message": "hi"})
    assert r.status_code == 503 and "Daily" in r.json()["detail"]


def test_index_has_tmdb_attribution_and_privacy(make_client):
    html = make_client().get("/").text
    assert "not endorsed or certified by TMDB" in html and "Delete my data" in html
