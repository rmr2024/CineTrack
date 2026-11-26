"""Long-term memory (preferences + watch history) and short-term memory (recent messages)."""

from __future__ import annotations

from collections import Counter, defaultdict
from dataclasses import dataclass
from datetime import date, timedelta

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models import Message, MovieCache, Preference, Recommendation, WatchHistory
from app.tmdb import GENRES, genre_id

RECENT_HISTORY_IN_PROMPT = 10


@dataclass
class UserMemory:
    preferences: dict[str, list[str]]
    watched_ids: set[int]
    disliked_ids: set[int]  # thumbs-down recommendations

    @property
    def avoid(self) -> list[str]:
        return self.preferences.get("avoid", [])

    @property
    def likes(self) -> list[str]:
        return self.preferences.get("like", [])

    @property
    def min_year(self) -> int | None:
        vals = self.preferences.get("min_year")
        return max(int(v) for v in vals) if vals else None

    @property
    def languages(self) -> list[str]:
        return self.preferences.get("language", [])


def load_memory(db: Session, user_id: str) -> UserMemory:
    prefs: dict[str, list[str]] = defaultdict(list)
    for kind, value in db.execute(
        select(Preference.kind, Preference.value).where(Preference.user_id == user_id).order_by(Preference.id)
    ):
        prefs[kind].append(value)
    watched = set(db.scalars(select(WatchHistory.tmdb_id).where(WatchHistory.user_id == user_id)))
    disliked = set(
        db.scalars(select(Recommendation.tmdb_id).where(Recommendation.user_id == user_id, Recommendation.feedback == -1))
    )
    return UserMemory(dict(prefs), watched, disliked)


def violates_avoid(movie: MovieCache, avoid: list[str]) -> str | None:
    """Return the avoid-preference a movie violates, if any.

    Genre-like values match TMDB genres; other values match title, overview words,
    director or cast (so "avoid tom cruise" works once details are cached)."""
    genres = {g.lower() for g in (movie.genres or [])}
    people = {p.lower() for p in ((movie.details or {}).get("directors", []) + (movie.details or {}).get("cast", []))}
    text = f" {movie.title.lower()} {(movie.overview or '').lower()} "
    for value in avoid:
        gid = genre_id(value)
        if gid is not None:
            if GENRES[gid].lower() in genres:
                return value
            continue
        if value in people or f" {value} " in text or value == movie.title.lower():
            return value
    return None


def summarize_for_prompt(db: Session, user_id: str, mem: UserMemory) -> str:
    lines: list[str] = []
    if mem.preferences:
        parts = [f"{k}: {', '.join(v)}" for k, v in sorted(mem.preferences.items())]
        lines.append("Preferences: " + "; ".join(parts))
    else:
        lines.append("Preferences: none saved yet")

    total = db.scalar(select(func.count()).select_from(WatchHistory).where(WatchHistory.user_id == user_id)) or 0
    if total == 0:
        lines.append("Watch history: empty")
        return "\n".join(lines)

    rows = db.execute(
        select(
            WatchHistory.watched_on, MovieCache.tmdb_id, MovieCache.title, MovieCache.year, WatchHistory.rating, MovieCache.genres
        )
        .join(MovieCache, MovieCache.tmdb_id == WatchHistory.tmdb_id)
        .where(WatchHistory.user_id == user_id)
        .order_by(WatchHistory.watched_on.desc(), WatchHistory.id.desc())
    ).all()
    genre_counts = Counter(g for r in rows for g in (r.genres or []))
    top = ", ".join(g for g, _ in genre_counts.most_common(3))
    lines.append(f"Watch history: {total} films; top genres: {top or 'n/a'}.")
    shown = rows[:RECENT_HISTORY_IN_PROMPT]
    lines.append(
        f"Most recent {len(shown)} (date | title [id] | rating):"
        + ("" if total <= len(shown) else " (older entries: use get_watch_history)")
    )
    for r in shown:
        rating = f" | {r.rating:g}/10" if r.rating is not None else ""
        lines.append(f"- {r.watched_on.isoformat()} | {r.title} ({r.year}) [{r.tmdb_id}]{rating}")
    return "\n".join(lines)


def recent_messages(db: Session, conversation_id: int, n: int) -> list[dict]:
    rows = list(
        db.scalars(select(Message).where(Message.conversation_id == conversation_id).order_by(Message.id.desc()).limit(n))
    )
    return [{"role": m.role, "content": m.content} for m in reversed(rows)]


def date_hints(today: date) -> str:
    monday = today - timedelta(days=today.weekday())
    first_this_month = today.replace(day=1)
    last_month_end = first_this_month - timedelta(days=1)
    return (
        f"Today is {today.isoformat()} ({today.strftime('%A')}). "
        f"'yesterday' = {(today - timedelta(days=1)).isoformat()}; "
        f"'last week' = the 7 days before today: {(today - timedelta(days=7)).isoformat()}..{(today - timedelta(days=1)).isoformat()}; "
        f"'this week' = {monday.isoformat()}..{today.isoformat()}; "
        f"'last month' = {last_month_end.replace(day=1).isoformat()}..{last_month_end.isoformat()}."
    )
