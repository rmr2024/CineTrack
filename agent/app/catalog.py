"""movie_cache repository: upserts TMDB payloads and maintains embeddings."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

import numpy as np
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.embeddings import Embedder, from_bytes, to_bytes
from app.models import MovieCache
from app.tmdb import TMDBApi, genre_names

DETAILS_TTL = timedelta(days=7)


def _year(release_date: str | None) -> int | None:
    if release_date and len(release_date) >= 4 and release_date[:4].isdigit():
        return int(release_date[:4])
    return None


def embedding_text(m: MovieCache) -> str:
    genres = ", ".join(m.genres or [])
    return f"{m.title}. Genres: {genres}. {m.overview or ''}"[:1000]


class Catalog:
    def __init__(self, tmdb: TMDBApi, embedder: Embedder):
        self.tmdb = tmdb
        self.embedder = embedder

    # ---- upserts ---------------------------------------------------------------
    def upsert_list_item(self, db: Session, item: dict) -> MovieCache:
        """Upsert from a search/discover/recommendations result (has genre_ids)."""
        m = db.get(MovieCache, item["id"])
        if m is None:
            m = MovieCache(tmdb_id=item["id"], title=item.get("title") or "Untitled")
            db.add(m)
        overview = item.get("overview") or ""
        if m.overview != overview:
            m.embedding = None  # text changed, re-embed lazily
        m.title = item.get("title") or m.title
        m.year = _year(item.get("release_date")) or m.year
        m.overview = overview
        if item.get("genre_ids") is not None:
            m.genres = genre_names(item["genre_ids"])
        m.original_language = item.get("original_language") or m.original_language
        m.poster_path = item.get("poster_path") or m.poster_path
        m.vote_average = item.get("vote_average", m.vote_average)
        m.vote_count = item.get("vote_count", m.vote_count)
        m.popularity = item.get("popularity", m.popularity)
        return m

    def upsert_many(self, db: Session, items: list[dict]) -> list[MovieCache]:
        out = [self.upsert_list_item(db, it) for it in items if it.get("id")]
        db.flush()
        return out

    def get_details(self, db: Session, movie_id: int) -> MovieCache:
        """Cached full details; refreshes from TMDB when missing or older than 7 days."""
        m = db.get(MovieCache, movie_id)
        fresh = (
            m is not None
            and m.details is not None
            and m.fetched_at is not None
            and (datetime.now(UTC) - _aware(m.fetched_at) < DETAILS_TTL)
        )
        if fresh:
            return m
        d = self.tmdb.details(movie_id)
        m = self.upsert_list_item(db, {**d, "genre_ids": [g["id"] for g in d.get("genres", [])]})
        crew = d.get("credits", {}).get("crew", [])
        cast = d.get("credits", {}).get("cast", [])
        m.runtime = d.get("runtime")
        m.details = {
            "directors": [c["name"] for c in crew if c.get("job") == "Director"][:3],
            "cast": [c["name"] for c in cast[:5]],
            "tagline": d.get("tagline") or "",
        }
        m.fetched_at = datetime.now(UTC)
        db.flush()
        return m

    # ---- embeddings ------------------------------------------------------------
    def ensure_embeddings(self, db: Session, movies: list[MovieCache]) -> None:
        missing = [m for m in movies if m.embedding is None or m.embedding_model != self.embedder.name]
        if not missing:
            return
        vecs = self.embedder.embed([embedding_text(m) for m in missing])
        for m, v in zip(missing, vecs, strict=True):
            m.embedding = to_bytes(v)
            m.embedding_model = self.embedder.name
        db.flush()

    def embedded_pool(self, db: Session) -> list[MovieCache]:
        return list(db.scalars(select(MovieCache).where(MovieCache.embedding_model == self.embedder.name)))

    @staticmethod
    def matrix(movies: list[MovieCache]) -> np.ndarray:
        return np.vstack([from_bytes(m.embedding) for m in movies]) if movies else np.zeros((0, 384))


def _aware(dt: datetime) -> datetime:
    return dt if dt.tzinfo else dt.replace(tzinfo=UTC)
