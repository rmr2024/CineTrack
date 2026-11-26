"""The agent loop: prompt assembly, tool execution, structured output, guardrails, persistence."""

from __future__ import annotations

import json
import re
import time
import uuid
from dataclasses import dataclass, field
from datetime import UTC, date, datetime

from pydantic import ValidationError
from sqlalchemy.orm import Session

from app.catalog import Catalog
from app.config import Settings
from app.db import Database
from app.limits import DailyLlmCap
from app.llm import LLMError, LLMProvider, LLMRateLimited, LLMResponse
from app.memory import date_hints, load_memory, recent_messages, summarize_for_prompt, violates_avoid
from app.models import Conversation, Message, MovieCache, Recommendation, ToolCallLog, User, utcnow
from app.schemas import AgentReply
from app.tools import TOOLS, ToolContext, ToolOutcome, execute_tool

SYSTEM_PROMPT = """You are CineTrack, the movie-recommendation assistant of the CineTrack app.
{dates}

Scope: movies and film-watching only. For anything else (coding, maths, news, homework, etc.) politely decline in one sentence, set "off_topic": true, return no recommendations and call no tools.

How to work:
- Use tools for facts; never invent tmdb_ids. Every recommended tmdb_id must come from a tool result.
- Taste-based requests ("something like X", "like what I watched last week") -> recommend_similar with seed_movie_ids (resolve titles with search_movies first if the id is unknown). Filter requests (genre, decade, language, rating) -> discover_movies.
- When the user states a lasting taste ("I hate horror", "I love Korean films", "nothing before 1990"), call save_preference. When they say they watched a film, resolve its id and call log_watched with any rating (convert to 0-10) and date.
- Resolve relative dates yourself from today's date. If the period you need is not fully covered by the memory below, call get_watch_history with since/until.
- Never recommend a film from the user's watch history or one matching an "avoid" preference.

Final answer: ONLY a JSON object, no markdown:
{{"reply": "<= 80 words", "recommendations": [{{"title": str, "tmdb_id": int, "year": int|null, "reason": "1 sentence tied to the user's taste", "confidence": 0.0-1.0}}], "off_topic": false}}
Use "recommendations": [] when not recommending; otherwise usually 3-5.

User memory:
{memory}"""

REPAIR_PROMPT = (
    "Your last message was not a valid JSON object of the required shape ({error}). "
    "Reply again with ONLY the JSON object: reply, recommendations, off_topic."
)


@dataclass
class TurnResult:
    conversation_id: int
    message_id: int
    reply: AgentReply  # after guardrails; what the user sees
    raw_reply: AgentReply | None  # model output before guardrails (None if unparseable)
    tool_outcomes: list[ToolOutcome]
    llm_calls: int
    latency_ms: int
    structured_first_try: bool
    repaired: bool
    guardrail_removed: list[dict] = field(default_factory=list)
    rec_rows: list[tuple[Recommendation, MovieCache]] = field(default_factory=list)
    error: str | None = None
    prompt_tokens: int = 0
    completion_tokens: int = 0


_FENCE = re.compile(r"^```(?:json)?\s*|\s*```$", re.MULTILINE)


def parse_reply(content: str | None) -> AgentReply:
    """Extract and validate the JSON reply. Raises ValueError with a model-readable reason."""
    if not content or not content.strip():
        raise ValueError("empty message")
    text = _FENCE.sub("", content.strip())
    start, end = text.find("{"), text.rfind("}")
    if start == -1 or end <= start:
        raise ValueError("no JSON object found")
    try:
        data = json.loads(text[start : end + 1])
    except json.JSONDecodeError as exc:
        raise ValueError(f"invalid JSON: {exc.msg}") from exc
    try:
        return AgentReply.model_validate(data)
    except ValidationError as exc:
        first = exc.errors()[0]
        raise ValueError(f"schema error at {'.'.join(map(str, first['loc']))}: {first['msg']}") from exc


class Agent:
    def __init__(self, db: Database, llm: LLMProvider, catalog: Catalog, settings: Settings, cap: DailyLlmCap | None = None):
        self.db = db
        self.llm = llm
        self.catalog = catalog
        self.settings = settings
        self.cap = cap or DailyLlmCap(db, settings.daily_llm_call_cap)
        self.tool_schemas = [t.openai_schema() for t in TOOLS.values()]

    # ------------------------------------------------------------------ public
    def chat(self, user_id: str, text: str, conversation_id: int | None = None, today: date | None = None) -> TurnResult:
        today = today or date.today()
        started = time.perf_counter()
        with self.db.session() as db:
            ensure_user(db, user_id)
            conv = self._conversation(db, user_id, conversation_id)
            history = recent_messages(db, conv.id, self.settings.short_term_messages)
            mem = load_memory(db, user_id)
            system = SYSTEM_PROMPT.format(dates=date_hints(today), memory=summarize_for_prompt(db, user_id, mem))
            messages: list[dict] = [{"role": "system", "content": system}, *history, {"role": "user", "content": text}]

            ctx = ToolContext(db=db, user_id=user_id, catalog=self.catalog, today=today)
            loop = self._run_loop(messages, ctx, started)
            final, removed = self._apply_guardrails(db, ctx, loop["reply"])

            latency_ms = int((time.perf_counter() - started) * 1000)
            db.add(Message(conversation_id=conv.id, user_id=user_id, role="user", content=text))
            msg = Message(
                conversation_id=conv.id,
                user_id=user_id,
                role="assistant",
                content=final.model_dump_json(),
                latency_ms=latency_ms,
                llm_calls=loop["llm_calls"],
                tool_call_count=len(loop["outcomes"]),
            )
            db.add(msg)
            db.flush()
            for o in loop["outcomes"]:
                db.add(
                    ToolCallLog(
                        user_id=user_id,
                        conversation_id=conv.id,
                        name=o.name[:40],
                        args=o.args,
                        latency_ms=o.latency_ms,
                        success=o.ok,
                        error=(o.error or None) and o.error[:500],
                    )
                )
            rec_rows = []
            for item in final.recommendations:
                row = Recommendation(
                    user_id=user_id,
                    message_id=msg.id,
                    tmdb_id=item.tmdb_id,
                    title=item.title,
                    year=item.year,
                    reason=item.reason,
                    confidence=item.confidence,
                )
                db.add(row)
                rec_rows.append((row, db.get(MovieCache, item.tmdb_id)))
            conv.updated_at = utcnow()
            db.flush()
            return TurnResult(
                conversation_id=conv.id,
                message_id=msg.id,
                reply=final,
                raw_reply=loop["raw"],
                tool_outcomes=loop["outcomes"],
                llm_calls=loop["llm_calls"],
                latency_ms=latency_ms,
                structured_first_try=loop["first_try"],
                repaired=loop["repaired"],
                guardrail_removed=removed,
                rec_rows=rec_rows,
                error=loop["error"],
                prompt_tokens=loop["pt"],
                completion_tokens=loop["ct"],
            )

    # ------------------------------------------------------------------ internals
    def _conversation(self, db: Session, user_id: str, conversation_id: int | None) -> Conversation:
        if conversation_id is not None:
            conv = db.get(Conversation, conversation_id)
            if conv is not None and conv.user_id == user_id:
                return conv
        conv = Conversation(user_id=user_id)
        db.add(conv)
        db.flush()
        return conv

    def _call_llm(self, messages: list[dict], tools: list[dict] | None) -> LLMResponse:
        self.cap.reserve()
        return self.llm.chat(messages, tools)

    def _run_loop(self, messages: list[dict], ctx: ToolContext, started: float) -> dict:
        s = self.settings
        outcomes: list[ToolOutcome] = []
        state = {"llm_calls": 0, "pt": 0, "ct": 0, "first_try": False, "repaired": False, "raw": None, "error": None}
        repair_attempts = 0
        bad_request_retries = 0
        first_final_seen = False
        while True:
            budget_left = s.max_tool_calls_per_turn - len(outcomes)
            out_of_time = time.perf_counter() - started > s.turn_timeout_s
            if state["llm_calls"] >= s.max_llm_calls_per_turn or out_of_time:
                state["error"] = "turn timeout" if out_of_time else "llm call budget exhausted"
                break
            force_final = budget_left <= 0 or state["llm_calls"] >= s.max_llm_calls_per_turn - 1 or repair_attempts > 0
            if budget_left <= 0 and not repair_attempts:
                messages.append(
                    {"role": "system", "content": "Tool budget for this turn is used up. Answer now with the JSON object."}
                )
            # Never hold a DB transaction open across a slow network call; tool side
            # effects (e.g. log_watched) are durable once executed.
            ctx.db.commit()
            try:
                resp = self._call_llm(messages, None if force_final else self.tool_schemas)
            except LLMRateLimited:
                raise
            except LLMError as exc:
                state["llm_calls"] += 1
                if "bad request" in str(exc) and bad_request_retries == 0:
                    bad_request_retries += 1  # e.g. Groq 'tool_use_failed': retry once
                    continue
                state["error"] = str(exc)
                break
            state["llm_calls"] += 1
            state["pt"] += resp.prompt_tokens
            state["ct"] += resp.completion_tokens

            if resp.tool_calls and not force_final:
                messages.append(
                    {
                        "role": "assistant",
                        "content": resp.content or "",
                        "tool_calls": [
                            {"id": tc.id, "type": "function", "function": {"name": tc.name, "arguments": tc.arguments}}
                            for tc in resp.tool_calls
                        ],
                    }
                )
                for tc in resp.tool_calls:
                    if len(outcomes) >= s.max_tool_calls_per_turn:
                        result = {"error": "tool budget exhausted; answer with what you have"}
                    else:
                        outcome = execute_tool(tc.name, tc.arguments, ctx)
                        outcomes.append(outcome)
                        result = outcome.result
                    messages.append(
                        {"role": "tool", "tool_call_id": tc.id, "content": json.dumps(result, separators=(",", ":"), default=str)}
                    )
                continue

            try:
                reply = parse_reply(resp.content)
                state["first_try"] = not first_final_seen
                state["repaired"] = first_final_seen
                state["raw"] = reply
                break
            except ValueError as exc:
                first_final_seen = True
                if repair_attempts >= 1:
                    state["error"] = f"unstructured reply: {exc}"
                    if resp.content and resp.content.strip():
                        state["raw"] = AgentReply(reply=resp.content.strip()[:2000])
                    break
                repair_attempts += 1
                messages.append({"role": "assistant", "content": resp.content or ""})
                messages.append({"role": "user", "content": REPAIR_PROMPT.format(error=exc)})
        state["outcomes"] = outcomes
        state["reply"] = state["raw"] or AgentReply(reply="Sorry, I couldn't finish that request. Please try rephrasing it.")
        return state

    def _apply_guardrails(self, db: Session, ctx: ToolContext, reply: AgentReply) -> tuple[AgentReply, list[dict]]:
        """Deterministic last line of defence: drop ungrounded, watched, avoided or disliked titles."""
        ctx.invalidate()
        mem = ctx.memory
        kept, removed = [], []
        for item in reply.recommendations:
            movie = db.get(MovieCache, item.tmdb_id)
            reason = None
            if movie is None:
                reason = "unknown tmdb_id (not from a tool result)"
            elif item.tmdb_id in mem.watched_ids:
                reason = "already watched"
            elif item.tmdb_id in mem.disliked_ids:
                reason = "thumbs-down earlier"
            elif (hit := violates_avoid(movie, mem.avoid)) is not None:
                reason = f"matches avoid preference '{hit}'"
            if reason:
                removed.append({"tmdb_id": item.tmdb_id, "title": item.title, "reason": reason})
                continue
            # Trust TMDB over the model for display fields.
            kept.append(item.model_copy(update={"title": movie.title, "year": movie.year or item.year}))
        if reply.off_topic:
            kept = []
        return reply.model_copy(update={"recommendations": kept}), removed


def ensure_user(db: Session, user_id: str) -> User:
    user = db.get(User, user_id)
    if user is None:
        user = User(id=user_id)
        db.add(user)
    user.last_seen_at = datetime.now(UTC)
    db.flush()
    return user


def new_user_id() -> str:
    return str(uuid.uuid4())
