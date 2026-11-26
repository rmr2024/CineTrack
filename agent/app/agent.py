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

Scope: movies and film-watching only. For anything else (coding, maths, news, homework, etc.) politely decline in one sentence: call only `respond` with off_topic=true and no recommendations.

How to work:
- Use tools for facts; never invent tmdb_ids. Every recommended tmdb_id must come from a tool result.
- Taste-based requests ("something like X", "like what I watched last week") -> recommend_similar with seed_movie_ids (resolve titles with search_movies first if the id is unknown). Filter requests (genre, decade, language, rating) -> discover_movies.
- When the user states a lasting taste ("I hate horror", "I love Korean films", "nothing before 1990"), call save_preference. When they say they watched a film, resolve its id and call log_watched with any rating (convert to 0-10) and date.
- Never do date arithmetic yourself: pass relative dates symbolically and the server computes exact dates. "like what I watched last week" -> recommend_similar(seed_period="last_week"); "what did I watch last month" -> get_watch_history(period="last_month"); "I watched X yesterday / last Saturday / 3 days ago" -> log_watched(when="yesterday" | "last_saturday", or days_ago=3). Use explicit YYYY-MM-DD only when the user gives a calendar date or a named month (use since/until).
- Never recommend a film from the user's watch history or one matching an "avoid" preference.
- Finish every turn by calling `respond` exactly once: reply (<= 80 words), recommendations (usually 3-5 when recommending, else []), off_topic. Each recommendation's reason is one sentence tied to the user's taste; confidence is 0-1.

User memory:
{memory}"""

# The final answer is itself a function call, so the provider enforces JSON shape and
# we validate it with Pydantic (AgentReply). Kept in sync with AgentReply by a unit test.
RESPOND_TOOL = {
    "type": "function",
    "function": {
        "name": "respond",
        "description": "Send the final answer to the user. Call exactly once, as the last step.",
        "parameters": {
            "type": "object",
            "properties": {
                "reply": {"type": "string", "description": "Message to the user, <= 80 words"},
                "recommendations": {
                    "type": "array",
                    "items": {
                        "type": "object",
                        "properties": {
                            "title": {"type": "string"},
                            "tmdb_id": {"type": "integer"},
                            "year": {"type": "integer"},
                            "reason": {"type": "string"},
                            "confidence": {"type": "number", "minimum": 0, "maximum": 1},
                        },
                        "required": ["title", "tmdb_id", "reason", "confidence"],
                    },
                },
                "off_topic": {"type": "boolean"},
            },
            "required": ["reply", "recommendations", "off_topic"],
        },
    },
}
FORCE_RESPOND = {"type": "function", "function": {"name": "respond"}}

REPAIR_PROMPT = "Your final answer was invalid ({error}). Call `respond` again with valid arguments."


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
    salvaged: bool = False  # recovered from a provider-rejected generation
    rate_limit_wait_ms: int = 0  # time spent sleeping on provider rate limits (included in latency_ms)
    guardrail_removed: list[dict] = field(default_factory=list)
    rec_rows: list[tuple[Recommendation, MovieCache]] = field(default_factory=list)
    error: str | None = None
    prompt_tokens: int = 0
    completion_tokens: int = 0


_FENCE = re.compile(r"^```(?:json)?\s*|\s*```$", re.MULTILINE)


def salvage_failed_generation(text: str) -> AgentReply | None:
    """gpt-oss sometimes emits the final answer as a call to a non-existent tool (e.g. "json"),
    which Groq rejects with tool_use_failed. If the rejected payload is a valid reply, keep it."""
    try:
        data = json.loads(text)
    except (json.JSONDecodeError, TypeError):
        return None
    if isinstance(data, dict) and isinstance(data.get("arguments"), (dict, str)):
        data = data["arguments"]
    try:
        return parse_reply(data if isinstance(data, str) else json.dumps(data))
    except ValueError:
        return None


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
                salvaged=loop["salvaged"],
                rate_limit_wait_ms=loop["rate_limit_wait_ms"],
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

    def _call_llm(
        self, messages: list[dict], tools: list[dict], tool_choice: str | dict, deadline: float, state: dict
    ) -> LLMResponse:
        """One LLM call, waiting out short per-minute rate limits (never daily quotas)."""
        attempts = 4
        for attempt in range(attempts):
            self.cap.reserve()
            try:
                return self.llm.chat(messages, tools, tool_choice)
            except LLMRateLimited as exc:
                wait = (exc.retry_after_s or 5.0) + 0.5
                too_long = wait > self.settings.llm_rate_limit_max_wait_s or time.perf_counter() + wait > deadline
                if exc.daily or too_long or attempt == attempts - 1:
                    raise
                time.sleep(wait)
                state["rate_limit_wait_ms"] += int(wait * 1000)
        raise AssertionError("unreachable")

    def _run_loop(self, messages: list[dict], ctx: ToolContext, started: float) -> dict:
        s = self.settings
        outcomes: list[ToolOutcome] = []
        state = {
            "llm_calls": 0,
            "pt": 0,
            "ct": 0,
            "first_try": False,
            "repaired": False,
            "salvaged": False,
            "rate_limit_wait_ms": 0,
            "raw": None,
            "error": None,
        }
        repair_attempts = 0
        bad_request_retries = 0
        first_final_seen = False
        deadline = started + s.turn_timeout_s

        def accept(reply: AgentReply) -> None:
            state["first_try"] = not first_final_seen
            state["repaired"] = first_final_seen
            state["raw"] = reply

        while True:
            out_of_time = time.perf_counter() > deadline
            if state["llm_calls"] >= s.max_llm_calls_per_turn or out_of_time:
                state["error"] = "turn timeout" if out_of_time else "llm call budget exhausted"
                break
            force_final = (
                len(outcomes) >= s.max_tool_calls_per_turn
                or state["llm_calls"] >= s.max_llm_calls_per_turn - 1
                or repair_attempts > 0
                or bad_request_retries > 0
            )
            tools = [RESPOND_TOOL] if force_final else [*self.tool_schemas, RESPOND_TOOL]
            # Never hold a DB transaction open across a slow network call; tool side
            # effects (e.g. log_watched) are durable once executed.
            ctx.db.commit()
            try:
                resp = self._call_llm(messages, tools, FORCE_RESPOND if force_final else "auto", deadline, state)
            except LLMRateLimited:
                raise
            except LLMError as exc:
                state["llm_calls"] += 1
                if (salvaged := salvage_failed_generation(exc.failed_generation)) is not None:
                    state["salvaged"] = True
                    accept(salvaged)
                    break
                if "bad request" in str(exc) and bad_request_retries == 0:
                    bad_request_retries += 1  # retry once, forcing the respond tool
                    continue
                state["error"] = str(exc) + (f" | generation: {exc.failed_generation[:300]}" if exc.failed_generation else "")
                break
            state["llm_calls"] += 1
            state["pt"] += resp.prompt_tokens
            state["ct"] += resp.completion_tokens

            work = [tc for tc in resp.tool_calls if tc.name != "respond"]
            respond = next((tc for tc in resp.tool_calls if tc.name == "respond"), None)
            if work and not force_final:
                messages.append(_assistant_tool_msg(resp.content, work))
                for tc in work:
                    if len(outcomes) >= s.max_tool_calls_per_turn:
                        result = {"error": "tool budget exhausted; call respond now"}
                    else:
                        outcome = execute_tool(tc.name, tc.arguments, ctx)
                        outcomes.append(outcome)
                        result = outcome.result
                    messages.append(
                        {"role": "tool", "tool_call_id": tc.id, "content": json.dumps(result, separators=(",", ":"), default=str)}
                    )
                continue

            try:
                accept(parse_reply(respond.arguments if respond else resp.content))
                break
            except ValueError as exc:
                first_final_seen = True
                if repair_attempts >= 1:
                    state["error"] = f"unstructured reply: {exc}"
                    if not respond and resp.content and resp.content.strip():
                        state["raw"] = AgentReply(reply=resp.content.strip()[:2000])
                    break
                repair_attempts += 1
                if respond:
                    messages.append(_assistant_tool_msg(resp.content, [respond]))
                    messages.append({"role": "tool", "tool_call_id": respond.id, "content": json.dumps({"error": str(exc)})})
                else:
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


def _assistant_tool_msg(content: str | None, calls: list) -> dict:
    return {
        "role": "assistant",
        "content": content or "",
        "tool_calls": [
            {"id": tc.id, "type": "function", "function": {"name": tc.name, "arguments": tc.arguments}} for tc in calls
        ],
    }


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
