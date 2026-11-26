"""Shared fixtures: a fake TMDB, a hashing embedder and a scripted LLM. No network access."""

from __future__ import annotations

import json
import sys
from datetime import date
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.catalog import Catalog  # noqa: E402
from app.config import Settings  # noqa: E402
from app.db import Database  # noqa: E402
from app.embeddings import HashingEmbedder  # noqa: E402
from app.llm import LLMResponse, ScriptedProvider, ToolCall  # noqa: E402
from app.tmdb import TMDBError  # noqa: E402
from app.tools import ToolContext  # noqa: E402

TODAY = date(2026, 11, 26)

# id: (title, year, genre_ids, overview)
MOVIES = {
    1: ("Space Odyssey", 1968, [878], "astronauts drift through space with a silent computer"),
    2: ("Star Signal", 2016, [878, 18], "a linguist decodes alien signal from space ships"),
    3: ("Black Hole Voyage", 2014, [878, 12], "astronauts travel through a wormhole in space to save humanity"),
    4: ("Haunted Manor", 2018, [27], "a family is terrorised by a ghost in a haunted house"),
    5: ("Cabin Scream", 2012, [27, 53], "teenagers in a cabin face a masked killer"),
    6: ("Laugh Riot", 2010, [35], "two friends start a wedding comedy club"),
    7: ("Mars Garden", 2015, [878, 12], "an astronaut stranded on mars grows potatoes in space"),
    8: ("Moon Station", 2009, [878, 18], "a lonely worker on a lunar space station meets his clone"),
    9: ("Romance in Paris", 2011, [10749, 35], "a writer falls in love in paris at midnight"),
    10: ("Orbit Ghost", 2019, [878, 27], "a haunted space station terrorises astronauts in orbit"),
    11: ("Desert Planet", 2021, [878, 12], "a noble family fights for a desert planet spice in space"),
    12: ("Seoul Thriller", 2019, [53, 18], "a poor family infiltrates a rich household in seoul"),
}


def tmdb_item(mid: int) -> dict:
    title, year, genres, overview = MOVIES[mid]
    return {
        "id": mid,
        "title": title,
        "release_date": f"{year}-05-01",
        "genre_ids": genres,
        "overview": overview,
        "original_language": "ko" if mid == 12 else "en",
        "poster_path": f"/p{mid}.jpg",
        "vote_average": 7.5,
        "vote_count": 1000,
        "popularity": 50.0 - mid,
    }


class FakeTMDB:
    def __init__(self):
        self.calls: list[tuple] = []

    def search(self, query, year=None):
        self.calls.append(("search", query))
        q = query.lower()
        return [tmdb_item(i) for i in MOVIES if q in MOVIES[i][0].lower() or any(w in MOVIES[i][3] for w in q.split())]

    def details(self, movie_id):
        self.calls.append(("details", movie_id))
        if movie_id not in MOVIES:
            raise TMDBError("movie not found")
        item = tmdb_item(movie_id)
        return {
            **item,
            "genres": [{"id": g} for g in item["genre_ids"]],
            "runtime": 120,
            "tagline": "",
            "credits": {"crew": [{"job": "Director", "name": f"Director {movie_id}"}], "cast": [{"name": f"Actor {movie_id}"}]},
        }

    def discover(self, params):
        self.calls.append(("discover", dict(params)))
        out = []
        with_g = params.get("with_genres")
        without = {int(g) for g in (params.get("without_genres") or "").split(",") if g}
        for i, (_, _, genres, _) in MOVIES.items():
            if with_g:
                wanted = {int(g) for g in with_g.replace("|", ",").split(",")}
                if "|" in with_g and not wanted & set(genres):
                    continue
                if "|" not in with_g and not wanted <= set(genres):
                    continue
            if without & set(genres):
                continue
            out.append(tmdb_item(i))
        return out

    def recommendations(self, movie_id):
        self.calls.append(("recommendations", movie_id))
        return [tmdb_item(i) for i in MOVIES if i != movie_id and set(MOVIES[i][2]) & set(MOVIES[movie_id][2])]


@pytest.fixture
def settings(tmp_path) -> Settings:
    return Settings(
        tmdb_api_key="test",
        llm_api_key="test",
        database_url=f"sqlite:///{(tmp_path / 't.db').as_posix()}",
        admin_password="s3cret",
        rate_limit_per_minute=100,
        daily_llm_call_cap=1000,
    )


@pytest.fixture
def database(settings) -> Database:
    db = Database(settings.database_url)
    db.create_all()
    return db


@pytest.fixture
def fake_tmdb() -> FakeTMDB:
    return FakeTMDB()


@pytest.fixture
def catalog(fake_tmdb) -> Catalog:
    return Catalog(fake_tmdb, HashingEmbedder())


@pytest.fixture
def ctx(database, catalog):
    from app.agent import ensure_user

    with database.session() as s:
        ensure_user(s, "u1")
        yield ToolContext(db=s, user_id="u1", catalog=catalog, today=TODAY)


def tool_call(name: str, args: dict, call_id: str = "c1") -> LLMResponse:
    return LLMResponse(content=None, tool_calls=[ToolCall(call_id, name, json.dumps(args))])


def final(reply: str = "ok", recs: list[dict] | None = None, off_topic: bool = False) -> LLMResponse:
    """The model finishing the turn via the `respond` tool."""
    return tool_call("respond", {"reply": reply, "recommendations": recs or [], "off_topic": off_topic}, "final")


def final_content(reply: str = "ok", recs: list[dict] | None = None) -> LLMResponse:
    """The model finishing with plain JSON content instead of the tool (fallback path)."""
    return LLMResponse(content=json.dumps({"reply": reply, "recommendations": recs or [], "off_topic": False}))


def rec(mid: int, confidence: float = 0.8) -> dict:
    return {
        "title": MOVIES[mid][0],
        "tmdb_id": mid,
        "year": MOVIES[mid][1],
        "reason": "fits your taste",
        "confidence": confidence,
    }


@pytest.fixture
def scripted():
    def make(*responses: LLMResponse) -> ScriptedProvider:
        return ScriptedProvider(list(responses))

    return make
