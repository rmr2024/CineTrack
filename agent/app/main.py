"""FastAPI application: chat API, feedback, privacy controls, admin stats, static UI."""

from __future__ import annotations

import html
import logging
import secrets
import threading
import uuid
from contextlib import asynccontextmanager
from datetime import UTC, datetime, timedelta
from pathlib import Path

from fastapi import Depends, FastAPI, HTTPException, Request, Response
from fastapi.responses import FileResponse, HTMLResponse, JSONResponse
from fastapi.security import HTTPBasic, HTTPBasicCredentials
from fastapi.staticfiles import StaticFiles
from sqlalchemy import case, delete, distinct, func, select

from app.agent import Agent
from app.catalog import Catalog
from app.config import Settings, get_settings
from app.db import Database
from app.embeddings import Embedder, SentenceTransformerEmbedder
from app.limits import DailyCapExceeded, DailyLlmCap, RateLimited, SlidingWindowLimiter
from app.llm import LLMProvider, LLMRateLimited, OpenAICompatibleProvider
from app.memory import load_memory
from app.models import (
    Conversation,
    LlmUsage,
    Message,
    Preference,
    Recommendation,
    ToolCallLog,
    User,
    WatchHistory,
)
from app.schemas import ChatRequest, ChatResponse, FeedbackRequest, RecommendationCard
from app.tmdb import TMDBApi, TMDBClient

log = logging.getLogger("cinetrack.agent")
STATIC_DIR = Path(__file__).parent / "static"
COOKIE = "ct_uid"
COOKIE_MAX_AGE = 60 * 60 * 24 * 365


def create_app(
    settings: Settings | None = None,
    *,
    llm: LLMProvider | None = None,
    tmdb: TMDBApi | None = None,
    embedder: Embedder | None = None,
) -> FastAPI:
    settings = settings or get_settings()
    database = Database(settings.database_url)
    database.create_all()
    tmdb = tmdb or TMDBClient(settings.tmdb_api_key, settings.tmdb_base_url, settings.tmdb_timeout_s)
    embedder = embedder or SentenceTransformerEmbedder(settings.embedding_model)
    llm = llm or OpenAICompatibleProvider(
        settings.llm_base_url,
        settings.llm_api_key,
        settings.llm_model,
        settings.llm_timeout_s,
        settings.llm_reasoning_effort,
    )
    catalog = Catalog(tmdb, embedder)
    cap = DailyLlmCap(database, settings.daily_llm_call_cap)
    agent = Agent(database, llm, catalog, settings, cap)
    limiter = SlidingWindowLimiter(settings.rate_limit_per_minute)

    admin_password = settings.admin_password
    if not admin_password:
        admin_password = secrets.token_urlsafe(18)
        print(f"[cinetrack-agent] ADMIN_PASSWORD not set; generated for this process: {admin_password}", flush=True)

    @asynccontextmanager
    async def lifespan(_app: FastAPI):
        # Load the embedding model in the background so the first chat turn is not slow.
        threading.Thread(target=lambda: embedder.embed(["warm-up"]), daemon=True).start()
        yield

    app = FastAPI(title="CineTrack Agent", version="1.0.0", lifespan=lifespan)
    app.state.db = database
    app.state.agent = agent
    basic = HTTPBasic(realm="CineTrack admin")

    # ------------------------------------------------------------------ identity
    def user_id_dep(request: Request, response: Response) -> str:
        raw = request.cookies.get(COOKIE, "")
        try:
            uid = str(uuid.UUID(raw))
        except ValueError:
            uid = str(uuid.uuid4())
            response.set_cookie(COOKIE, uid, max_age=COOKIE_MAX_AGE, httponly=True, samesite="lax", secure=settings.cookie_secure)
        return uid

    def poster(path: str | None) -> str | None:
        return f"{settings.tmdb_image_base_url}/w342{path}" if path else None

    # ------------------------------------------------------------------ routes
    @app.get("/", include_in_schema=False)
    def index() -> FileResponse:
        return FileResponse(STATIC_DIR / "index.html")

    @app.get("/healthz")
    def healthz() -> dict:
        return {"ok": True}

    @app.post("/api/chat", response_model=ChatResponse)
    def chat(body: ChatRequest, uid: str = Depends(user_id_dep)) -> ChatResponse | JSONResponse:
        try:
            limiter.check(uid)
        except RateLimited as exc:
            return JSONResponse(
                {"detail": "Too many messages, slow down a little."},
                status_code=429,
                headers={"Retry-After": str(exc.retry_after_s)},
            )
        today = datetime.now(UTC).date()
        # Use the browser's local date for "yesterday"/"last week" if it is plausible.
        if body.client_date and abs((body.client_date - today).days) <= 1:
            today = body.client_date
        try:
            turn = agent.chat(uid, body.message.strip(), body.conversation_id, today=today)
        except DailyCapExceeded:
            return JSONResponse({"detail": "Daily AI budget reached. Please come back tomorrow."}, status_code=503)
        except LLMRateLimited as exc:
            retry = int(exc.retry_after_s or 30)
            return JSONResponse(
                {"detail": "The AI model is busy. Try again shortly."}, status_code=503, headers={"Retry-After": str(retry)}
            )
        if turn.error:
            log.warning("turn %s finished with error: %s", turn.message_id, turn.error)
        cards = [
            RecommendationCard(
                rec_id=row.id,
                title=row.title,
                tmdb_id=row.tmdb_id,
                year=row.year,
                reason=row.reason,
                confidence=row.confidence,
                poster_url=poster(movie.poster_path if movie else None),
                genres=(movie.genres if movie else []) or [],
            )
            for row, movie in turn.rec_rows
        ]
        return ChatResponse(
            conversation_id=turn.conversation_id,
            reply=turn.reply.reply,
            recommendations=cards,
            off_topic=turn.reply.off_topic,
            tools_used=[o.name for o in turn.tool_outcomes],
            latency_ms=turn.latency_ms,
        )

    @app.post("/api/feedback")
    def feedback(body: FeedbackRequest, uid: str = Depends(user_id_dep)) -> dict:
        with database.session() as db:
            rec = db.get(Recommendation, body.rec_id)
            if rec is None or rec.user_id != uid:
                raise HTTPException(404, "recommendation not found")
            rec.feedback = body.value
            rec.feedback_at = datetime.now(UTC)
        return {"ok": True}

    @app.get("/api/me")
    def me(uid: str = Depends(user_id_dep)) -> dict:
        with database.session() as db:
            if db.get(User, uid) is None:
                return {"preferences": {}, "watch_history": [], "messages": 0}
            mem = load_memory(db, uid)
            rows = db.scalars(
                select(WatchHistory).where(WatchHistory.user_id == uid).order_by(WatchHistory.watched_on.desc()).limit(50)
            )
            history = [
                {"date": r.watched_on.isoformat(), "title": r.movie.title, "tmdb_id": r.tmdb_id, "rating": r.rating} for r in rows
            ]
            n_msgs = db.scalar(select(func.count()).select_from(Message).where(Message.user_id == uid))
        return {"preferences": mem.preferences, "watch_history": history, "messages": n_msgs}

    @app.delete("/api/me")
    def delete_me(response: Response, uid: str = Depends(user_id_dep)) -> dict:
        """'Delete my data': removes every row tied to this anonymous ID and clears the cookie."""
        with database.session() as db:
            counts = {}
            for model in (Recommendation, ToolCallLog, Message, WatchHistory, Preference, Conversation):
                counts[model.__tablename__] = db.execute(delete(model).where(model.user_id == uid)).rowcount
            counts["users"] = db.execute(delete(User).where(User.id == uid)).rowcount
        response.delete_cookie(COOKIE)
        return {"deleted": counts}

    # ------------------------------------------------------------------ admin
    def require_admin(creds: HTTPBasicCredentials = Depends(basic)) -> None:
        ok_user = secrets.compare_digest(creds.username.encode(), b"admin")
        ok_pass = secrets.compare_digest(creds.password.encode(), admin_password.encode())
        if not (ok_user and ok_pass):
            raise HTTPException(401, "invalid credentials", headers={"WWW-Authenticate": "Basic"})

    @app.get("/admin/stats.json", dependencies=[Depends(require_admin)])
    def admin_stats_json() -> dict:
        return compute_stats(database, settings)

    @app.get("/admin/stats", response_class=HTMLResponse, dependencies=[Depends(require_admin)])
    def admin_stats() -> str:
        return render_stats_html(compute_stats(database, settings))

    app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")
    return app


def _percentile(values: list[int], pct: float) -> int | None:
    if not values:
        return None
    ordered = sorted(values)
    idx = min(len(ordered) - 1, max(0, round(pct / 100 * (len(ordered) - 1))))
    return ordered[idx]


def compute_stats(database: Database, settings: Settings) -> dict:
    now = datetime.now(UTC)
    day_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
    week_start = now - timedelta(days=7)
    with database.session() as db:

        def active_since(ts: datetime) -> int:
            return (
                db.scalar(select(func.count(distinct(Message.user_id))).where(Message.role == "user", Message.created_at >= ts))
                or 0
            )

        returning_q = (
            select(Message.user_id)
            .where(Message.role == "user")
            .group_by(Message.user_id)
            .having(func.count(distinct(func.date(Message.created_at))) >= 2)
        )
        returning = db.scalar(select(func.count()).select_from(returning_q.subquery())) or 0
        up = db.scalar(select(func.count()).where(Recommendation.feedback == 1)) or 0
        down = db.scalar(select(func.count()).where(Recommendation.feedback == -1)) or 0
        lat = list(
            db.scalars(
                select(Message.latency_ms).where(
                    Message.role == "assistant", Message.latency_ms.is_not(None), Message.created_at >= week_start
                )
            )
        )
        tool_calls = list(
            db.scalars(select(Message.tool_call_count).where(Message.role == "assistant", Message.created_at >= week_start))
        )
        tools = [
            {"name": n, "calls": c, "success_rate": round(ok / c, 3) if c else None, "avg_latency_ms": int(avg or 0)}
            for n, c, ok, avg in db.execute(
                select(
                    ToolCallLog.name,
                    func.count(),
                    func.sum(case((ToolCallLog.success, 1), else_=0)),
                    func.avg(ToolCallLog.latency_ms),
                )
                .where(ToolCallLog.created_at >= week_start)
                .group_by(ToolCallLog.name)
                .order_by(func.count().desc())
            )
        ]
        llm_today = db.scalar(select(LlmUsage.calls).where(LlmUsage.day == now.date())) or 0
        return {
            "generated_at": now.isoformat(timespec="seconds"),
            "users_total": db.scalar(select(func.count()).select_from(User)) or 0,
            "daily_active_users": active_since(day_start),
            "weekly_active_users": active_since(week_start),
            "returning_users": returning,
            "recommendations_shown": db.scalar(select(func.count()).select_from(Recommendation)) or 0,
            "thumbs_up": up,
            "thumbs_down": down,
            "thumbs_up_rate": round(up / (up + down), 3) if (up + down) else None,
            "turns_7d": len(lat),
            "latency_ms_avg_7d": int(sum(lat) / len(lat)) if lat else None,
            "latency_ms_p50_7d": _percentile(lat, 50),
            "latency_ms_p95_7d": _percentile(lat, 95),
            "tool_calls_per_turn_7d": round(sum(t or 0 for t in tool_calls) / len(tool_calls), 2) if tool_calls else None,
            "tools_7d": tools,
            "llm_calls_today": llm_today,
            "llm_daily_cap": settings.daily_llm_call_cap,
        }


def render_stats_html(s: dict) -> str:
    def fmt(v):
        return "–" if v is None else html.escape(str(v))

    labels = {
        "users_total": "Users (all time)",
        "daily_active_users": "Daily active users (UTC today)",
        "weekly_active_users": "Weekly active users (7d)",
        "returning_users": "Returning users (active on ≥2 days)",
        "recommendations_shown": "Recommendation cards shown",
        "thumbs_up_rate": "Thumbs-up rate",
        "thumbs_up": "Thumbs up",
        "thumbs_down": "Thumbs down",
        "turns_7d": "Turns (7d)",
        "latency_ms_avg_7d": "Avg turn latency, ms (7d)",
        "latency_ms_p50_7d": "p50 latency, ms (7d)",
        "latency_ms_p95_7d": "p95 latency, ms (7d)",
        "tool_calls_per_turn_7d": "Tool calls per turn (7d)",
        "llm_calls_today": "LLM calls today",
        "llm_daily_cap": "Daily LLM cap",
    }
    rows = "".join(f"<tr><th>{html.escape(lbl)}</th><td>{fmt(s[k])}</td></tr>" for k, lbl in labels.items())
    tool_rows = (
        "".join(
            f"<tr><td>{html.escape(t['name'])}</td><td>{t['calls']}</td><td>{fmt(t['success_rate'])}</td><td>{t['avg_latency_ms']}</td></tr>"
            for t in s["tools_7d"]
        )
        or "<tr><td colspan=4>No tool calls yet</td></tr>"
    )
    return f"""<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>CineTrack Agent · Admin</title>
<link rel="stylesheet" href="/static/styles.css"></head><body class="admin">
<main><h1>Admin stats</h1><p class="muted">Generated {fmt(s["generated_at"])} · <a href="/admin/stats.json">JSON</a></p>
<table class="stats">{rows}</table><h2>Tools (7d)</h2>
<table class="stats"><tr><th>Tool</th><th>Calls</th><th>Success</th><th>Avg ms</th></tr>{tool_rows}</table></main></body></html>"""


def get_app() -> FastAPI:
    """Factory for `uvicorn app.main:get_app --factory`."""
    logging.basicConfig(level=logging.INFO)
    return create_app()
