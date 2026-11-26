"""Typed, argument-validated tools exposed to the LLM via function calling."""

from __future__ import annotations

import json
import time
from collections.abc import Callable
from dataclasses import dataclass, field
from datetime import date, timedelta
from typing import Any

import numpy as np
from pydantic import BaseModel, ValidationError
from sqlalchemy import delete, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app import schemas as S
from app.catalog import Catalog
from app.dates import period_range, relative_day
from app.memory import UserMemory, load_memory, violates_avoid
from app.models import MovieCache, Preference, WatchHistory
from app.tmdb import GENRES, TMDBError, genre_id


class ToolError(Exception):
    """An error message that is safe and useful to show the model."""


@dataclass
class ToolContext:
    db: Session
    user_id: str
    catalog: Catalog
    today: date
    _memory: UserMemory | None = field(default=None, repr=False)
    # Values the server computed from symbolic args (e.g. when='yesterday' -> date). They are logged
    # next to the model's raw arguments so tool_calls shows exactly what was executed.
    resolved: dict = field(default_factory=dict)

    @property
    def memory(self) -> UserMemory:
        if self._memory is None:
            self._memory = load_memory(self.db, self.user_id)
        return self._memory

    def invalidate(self) -> None:
        self._memory = None


def compact(m: MovieCache, overview_chars: int = 160) -> dict:
    ov = m.overview or ""
    return {
        "id": m.tmdb_id,
        "title": m.title,
        "year": m.year,
        "genres": m.genres or [],
        "rating": round(m.vote_average, 1) if m.vote_average is not None else None,
        "overview": ov if len(ov) <= overview_chars else ov[: overview_chars - 1] + "…",
    }


# ------------------------------------------------------------------ implementations

MIN_VOTES = 200  # recommend_similar ignores very obscure titles (noisy ratings, thin metadata)


def search_movies(ctx: ToolContext, a: S.SearchMoviesArgs) -> dict:
    movies = ctx.catalog.upsert_many(ctx.db, ctx.catalog.tmdb.search(a.query, a.year)[:8])
    watched = ctx.memory.watched_ids
    return {"results": [{**compact(m, 120), "watched": m.tmdb_id in watched} for m in movies]}


def get_movie_details(ctx: ToolContext, a: S.GetMovieDetailsArgs) -> dict:
    m = ctx.catalog.get_details(ctx.db, a.movie_id)
    d = m.details or {}
    return {
        **compact(m, 400),
        "runtime_min": m.runtime,
        "directors": d.get("directors", []),
        "cast": d.get("cast", []),
        "original_language": m.original_language,
        "watched": m.tmdb_id in ctx.memory.watched_ids,
    }


_SORT = {"popularity": "popularity.desc", "rating": "vote_average.desc", "release_date": "primary_release_date.desc"}


def _genre_ids(names: list[str]) -> list[int]:
    ids = []
    for n in names:
        gid = genre_id(n)
        if gid is None:
            raise ToolError(f"unknown genre '{n}'. Valid: {', '.join(GENRES.values())}")
        ids.append(gid)
    return ids


def discover_movies(ctx: ToolContext, a: S.DiscoverMoviesArgs) -> dict:
    mem = ctx.memory
    include = _genre_ids(a.genres)
    exclude = set(_genre_ids(a.exclude_genres))
    exclude |= {gid for v in mem.avoid if (gid := genre_id(v)) is not None}
    year_from = a.year_from or mem.min_year
    params: dict[str, Any] = {
        "with_genres": ",".join(map(str, include)) or None,
        "without_genres": ",".join(map(str, sorted(exclude))) or None,
        "primary_release_date.gte": f"{year_from}-01-01" if year_from else None,
        "primary_release_date.lte": f"{a.year_to}-12-31" if a.year_to else ctx.today.isoformat(),
        "vote_average.gte": a.min_rating,
        "vote_count.gte": 300 if a.sort_by == "rating" else 50,
        "with_original_language": a.language,
        "sort_by": _SORT[a.sort_by],
    }
    movies = ctx.catalog.upsert_many(ctx.db, ctx.catalog.tmdb.discover(params))
    out = [
        compact(m, 120)
        for m in movies
        if m.tmdb_id not in mem.watched_ids and m.tmdb_id not in mem.disliked_ids and not violates_avoid(m, mem.avoid)
    ][:10]
    return {"results": out, "note": "watched films and avoided genres already excluded"}


def get_watch_history(ctx: ToolContext, a: S.GetWatchHistoryArgs) -> dict:
    if a.period:
        since, until = period_range(a.period, ctx.today)
        a = a.model_copy(update={"since": since, "until": until})
        ctx.resolved.update(since=since.isoformat(), until=until.isoformat())
    q = select(WatchHistory).where(WatchHistory.user_id == ctx.user_id)
    if a.since:
        q = q.where(WatchHistory.watched_on >= a.since)
    if a.until:
        q = q.where(WatchHistory.watched_on <= a.until)
    rows = list(ctx.db.scalars(q.order_by(WatchHistory.watched_on.desc(), WatchHistory.id.desc()).limit(a.limit)))
    return {
        "range": {"since": a.since and a.since.isoformat(), "until": a.until and a.until.isoformat()},
        "count": len(rows),
        "entries": [
            {
                "date": r.watched_on.isoformat(),
                "movie_id": r.tmdb_id,
                "title": r.movie.title,
                "year": r.movie.year,
                "genres": r.movie.genres or [],
                "rating": r.rating,
            }
            for r in rows
        ],
    }


def log_watched(ctx: ToolContext, a: S.LogWatchedArgs) -> dict:
    if a.when:
        when = relative_day(a.when, ctx.today)
    elif a.days_ago is not None:
        when = ctx.today - timedelta(days=a.days_ago)
    else:
        when = a.date or ctx.today
    ctx.resolved["date"] = when.isoformat()
    if when > ctx.today:
        raise ToolError(f"date {when} is in the future (today is {ctx.today})")
    m = ctx.catalog.get_details(ctx.db, a.movie_id)  # validates the id exists
    existing = ctx.db.scalar(
        select(WatchHistory).where(
            WatchHistory.user_id == ctx.user_id, WatchHistory.tmdb_id == a.movie_id, WatchHistory.watched_on == when
        )
    )
    if existing:
        if a.rating is not None:
            existing.rating = a.rating
        status = "updated"
    else:
        ctx.db.add(WatchHistory(user_id=ctx.user_id, tmdb_id=a.movie_id, watched_on=when, rating=a.rating))
        status = "logged"
    ctx.db.flush()
    ctx.invalidate()
    return {"status": status, "movie_id": m.tmdb_id, "title": m.title, "date": when.isoformat(), "rating": a.rating}


_OPPOSITE = {"like": "avoid", "avoid": "like"}


def save_preference(ctx: ToolContext, a: S.SavePreferenceArgs) -> dict:
    if a.kind in _OPPOSITE:  # "I like horror now" supersedes an earlier "avoid horror"
        ctx.db.execute(
            delete(Preference).where(
                Preference.user_id == ctx.user_id, Preference.kind == _OPPOSITE[a.kind], Preference.value == a.value
            )
        )
    try:
        with ctx.db.begin_nested():
            ctx.db.add(Preference(user_id=ctx.user_id, kind=a.kind, value=a.value))
        status = "saved"
    except IntegrityError:
        status = "already saved"
    ctx.invalidate()
    return {"status": status, "preferences": ctx.memory.preferences}


def recommend_similar(ctx: ToolContext, a: S.RecommendSimilarArgs) -> dict:
    cat, db, mem = ctx.catalog, ctx.db, ctx.memory
    seeds: list[MovieCache] = []
    errors: list[str] = []
    seed_ids = list(a.seed_movie_ids)
    if a.seed_period:
        since, until = period_range(a.seed_period, ctx.today)
        period_ids = list(
            db.scalars(
                select(WatchHistory.tmdb_id)
                .where(WatchHistory.user_id == ctx.user_id, WatchHistory.watched_on.between(since, until))
                .order_by(WatchHistory.watched_on.desc())
            )
        )
        if not period_ids and not seed_ids and not a.text:
            raise ToolError(f"no films logged in {a.seed_period} ({since}..{until}); ask the user or use text")
        seed_ids = list(dict.fromkeys(period_ids + seed_ids))
        ctx.resolved.update(seed_movie_ids=seed_ids[:5], seed_range=f"{since.isoformat()}..{until.isoformat()}")
    # 1) Candidate generation: TMDB neighbours of the seeds + genre-based discovery.
    for sid in seed_ids[:5]:
        try:
            seeds.append(cat.get_details(db, sid))
            cat.upsert_many(db, cat.tmdb.recommendations(sid))
        except TMDBError as exc:
            errors.append(f"seed {sid}: {exc}")
    text_genres: list[int] = []
    if a.text:
        lowered = a.text.lower()
        text_genres = [gid for gid, name in GENRES.items() if name.lower() in lowered]
        text_genres += [
            gid
            for alias in ("sci-fi", "scifi", "animated", "anime", "romantic", "scary")
            if alias in lowered and (gid := genre_id(alias))
        ]
        if text_genres:
            cat.upsert_many(
                db,
                cat.tmdb.discover(
                    {"with_genres": "|".join(map(str, set(text_genres))), "vote_count.gte": 300, "sort_by": "popularity.desc"}
                ),
            )
    like_genres = [gid for v in mem.likes if (gid := genre_id(v)) is not None]
    if like_genres and not seeds:
        cat.upsert_many(
            db,
            cat.tmdb.discover(
                {"with_genres": "|".join(map(str, like_genres)), "vote_count.gte": 300, "sort_by": "vote_average.desc"}
            ),
        )
    pool = cat.embedded_pool(db)
    if len(pool) < 80:
        cat.upsert_many(db, cat.tmdb.discover({"vote_count.gte": 2000, "sort_by": "vote_average.desc"}))
        cat.upsert_many(db, cat.tmdb.discover({"vote_count.gte": 500, "sort_by": "popularity.desc"}))
    if not seeds and not (a.text and a.text.strip()):
        raise ToolError("no valid seeds: " + "; ".join(errors))

    # 2) Embed anything new, then score the whole cached pool by cosine similarity.
    new_rows = [m for m in db.new if isinstance(m, MovieCache)] + list(
        db.scalars(select(MovieCache).where(MovieCache.embedding.is_(None)))
    )
    cat.ensure_embeddings(db, list({m.tmdb_id: m for m in new_rows + seeds}.values()))
    pool = cat.embedded_pool(db)
    query_parts = [cat.matrix(seeds).mean(axis=0)] if seeds else []
    if a.text:
        query_parts.append(cat.embedder.embed([a.text])[0])
    q = np.mean(query_parts, axis=0)
    q = q / (np.linalg.norm(q) or 1.0)
    sims = cat.matrix(pool) @ q

    # 3) Filter (watched, avoid, disliked, min_year, obscure) and lightly boost liked genres.
    seed_ids = {m.tmdb_id for m in seeds}
    liked_names = {GENRES[g].lower() for g in like_genres}
    scored = []
    for m, sim in zip(pool, sims, strict=True):
        if m.tmdb_id in seed_ids or m.tmdb_id in mem.watched_ids or m.tmdb_id in mem.disliked_ids:
            continue
        if violates_avoid(m, mem.avoid) or (mem.min_year and (m.year or 0) < mem.min_year):
            continue
        if (m.vote_count or 0) < MIN_VOTES:
            continue
        boost = 0.03 * len(liked_names & {g.lower() for g in m.genres or []})
        boost += 0.02 if m.original_language in mem.languages else 0.0
        # Small quality prior so a well-loved film beats an obscure one at equal similarity.
        boost += 0.05 * max(-1.0, min(1.0, ((m.vote_average or 6.5) - 6.5) / 2.5))
        scored.append((float(sim) + boost, float(sim), m))
    scored.sort(key=lambda t: t[0], reverse=True)
    return {
        "seeds": [{"id": m.tmdb_id, "title": m.title} for m in seeds],
        "results": [{**compact(m, 120), "similarity": round(sim, 3)} for _, sim, m in scored[: a.k]],
        "excluded": "watched films, avoid-preferences and thumbs-down titles removed",
        **({"errors": errors} if errors else {}),
    }


# ------------------------------------------------------------------ registry


@dataclass(frozen=True)
class Tool:
    name: str
    args_model: type[BaseModel]
    fn: Callable[[ToolContext, Any], dict]

    def openai_schema(self) -> dict:
        return {
            "type": "function",
            "function": {
                "name": self.name,
                "description": " ".join((self.args_model.__doc__ or "").split()),
                "parameters": _clean_schema(self.args_model.model_json_schema()),
            },
        }


def _clean_schema(node: Any) -> Any:
    """Shrink Pydantic JSON schema: drop titles, collapse Optional[X] to X (saves prompt tokens)."""
    if isinstance(node, dict):
        if "anyOf" in node:
            non_null = [n for n in node["anyOf"] if n.get("type") != "null"]
            if len(non_null) == 1:
                merged = {**non_null[0], **{k: v for k, v in node.items() if k != "anyOf"}}
                return _clean_schema(merged)
        return {
            k: _clean_schema(v)
            for k, v in node.items()
            if not (k == "title" and isinstance(v, str)) and not (k == "default" and v is None)
        }
    if isinstance(node, list):
        return [_clean_schema(n) for n in node]
    return node


TOOLS: dict[str, Tool] = {
    t.name: t
    for t in [
        Tool("search_movies", S.SearchMoviesArgs, search_movies),
        Tool("get_movie_details", S.GetMovieDetailsArgs, get_movie_details),
        Tool("discover_movies", S.DiscoverMoviesArgs, discover_movies),
        Tool("get_watch_history", S.GetWatchHistoryArgs, get_watch_history),
        Tool("log_watched", S.LogWatchedArgs, log_watched),
        Tool("save_preference", S.SavePreferenceArgs, save_preference),
        Tool("recommend_similar", S.RecommendSimilarArgs, recommend_similar),
    ]
}


@dataclass
class ToolOutcome:
    name: str
    args: dict
    ok: bool
    result: dict
    error: str | None
    latency_ms: int


def execute_tool(name: str, raw_args: str | dict | None, ctx: ToolContext) -> ToolOutcome:
    start = time.perf_counter()
    args_for_log: dict = {}
    try:
        tool = TOOLS.get(name)
        if tool is None:
            raise ToolError(f"unknown tool '{name}'")
        parsed = json.loads(raw_args) if isinstance(raw_args, str) and raw_args.strip() else (raw_args or {})
        if not isinstance(parsed, dict):
            raise ToolError("arguments must be a JSON object")
        args_for_log = parsed
        args = tool.args_model.model_validate(parsed)
        ctx.resolved = {}
        with ctx.db.begin_nested():  # a failing tool must not poison the turn's transaction
            result = tool.fn(ctx, args)
        ok, error = True, None
    except ValidationError as exc:
        ok, error = (
            False,
            "invalid arguments: " + "; ".join(f"{'.'.join(map(str, e['loc'])) or 'args'}: {e['msg']}" for e in exc.errors()),
        )
    except json.JSONDecodeError:
        ok, error = False, "arguments were not valid JSON"
    except (ToolError, TMDBError) as exc:
        ok, error = False, str(exc)
    except Exception as exc:  # defensive: never crash the turn on a tool bug
        ok, error = False, f"internal tool error ({type(exc).__name__})"
    if not ok:
        ctx.invalidate()
        result = {"error": error}
    logged = {**args_for_log, **ctx.resolved} if ok else args_for_log
    ctx.resolved = {}
    return ToolOutcome(name, logged, ok, result, error, int((time.perf_counter() - start) * 1000))
