"""Thin TMDB v3 client with a small in-process TTL cache for list endpoints."""

from __future__ import annotations

import time
from typing import Any, Protocol

import httpx

# TMDB movie genre ids are stable; hardcoding avoids an API round-trip per request.
GENRES: dict[int, str] = {
    28: "Action",
    12: "Adventure",
    16: "Animation",
    35: "Comedy",
    80: "Crime",
    99: "Documentary",
    18: "Drama",
    10751: "Family",
    14: "Fantasy",
    36: "History",
    27: "Horror",
    10402: "Music",
    9648: "Mystery",
    10749: "Romance",
    878: "Science Fiction",
    10770: "TV Movie",
    53: "Thriller",
    10752: "War",
    37: "Western",
}
_ALIASES = {
    "sci-fi": 878,
    "scifi": 878,
    "sci fi": 878,
    "science fiction": 878,
    "musical": 10402,
    "romantic": 10749,
    "romance": 10749,
    "animated": 16,
    "anime": 16,
    "kids": 10751,
    "documentaries": 99,
    "thrillers": 53,
    "comedies": 35,
    "horror movies": 27,
    "scary": 27,
    "war movies": 10752,
    "westerns": 37,
    "crime": 80,
    "historical": 36,
    "suspense": 53,
}


def genre_id(name: str) -> int | None:
    key = name.strip().lower()
    for gid, gname in GENRES.items():
        if gname.lower() == key:
            return gid
    return _ALIASES.get(key)


def genre_names(ids: list[int]) -> list[str]:
    return [GENRES[i] for i in ids if i in GENRES]


class TMDBError(RuntimeError):
    pass


class TMDBApi(Protocol):
    def search(self, query: str, year: int | None = None) -> list[dict]: ...
    def details(self, movie_id: int) -> dict: ...
    def discover(self, params: dict[str, Any]) -> list[dict]: ...
    def recommendations(self, movie_id: int) -> list[dict]: ...


class TMDBClient:
    def __init__(self, api_key: str, base_url: str, timeout_s: float = 10.0, ttl_s: float = 3600):
        if not api_key:
            raise TMDBError("TMDB_API_KEY is not configured")
        self._api_key = api_key
        self._http = httpx.Client(base_url=base_url.rstrip("/") + "/", timeout=timeout_s)
        self._ttl = ttl_s
        self._cache: dict[tuple, tuple[float, Any]] = {}

    def _get(self, path: str, params: dict[str, Any] | None = None) -> Any:
        params = {k: v for k, v in (params or {}).items() if v is not None}
        key = (path, tuple(sorted(params.items())))
        hit = self._cache.get(key)
        if hit and time.monotonic() - hit[0] < self._ttl:
            return hit[1]
        for attempt in range(3):
            try:
                r = self._http.get(path.lstrip("/"), params={**params, "api_key": self._api_key})
            except httpx.TransportError as exc:  # network blip: retry with backoff
                if attempt == 2:
                    raise TMDBError(f"TMDB unreachable: {type(exc).__name__}") from exc
                time.sleep(0.5 * (attempt + 1))
                continue
            if r.status_code == 429 and attempt < 2:
                time.sleep(float(r.headers.get("retry-after", 1)))
                continue
            if r.status_code == 404:
                raise TMDBError("movie not found")
            if r.status_code >= 400:
                raise TMDBError(f"TMDB error {r.status_code}")
            data = r.json()
            if len(self._cache) > 2000:
                self._cache.clear()
            self._cache[key] = (time.monotonic(), data)
            return data
        raise TMDBError("TMDB retries exhausted")

    def search(self, query: str, year: int | None = None) -> list[dict]:
        return self._get("search/movie", {"query": query, "year": year, "include_adult": "false"})["results"]

    def details(self, movie_id: int) -> dict:
        return self._get(f"movie/{movie_id}", {"append_to_response": "credits"})

    def discover(self, params: dict[str, Any]) -> list[dict]:
        return self._get("discover/movie", {"include_adult": "false", **params})["results"]

    def recommendations(self, movie_id: int) -> list[dict]:
        return self._get(f"movie/{movie_id}/recommendations")["results"]
