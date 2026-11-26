"""Run the scripted eval conversations against the real LLM + TMDB and write evals/report.md.

Usage (from agent/):
    python -m evals.run_evals            # resume where the last run stopped
    python -m evals.run_evals --fresh    # start over
    python -m evals.run_evals --only date_last_week_similar

Progress is appended to evals/results.jsonl after every conversation, so a rate-limit
interruption never loses finished work. Per-minute limits are waited out inside the agent;
if a conversation still fails on a rate limit, the runner waits and retries it from scratch
with a fresh user. A per-day quota stops the run (unless --max-daily-wait allows waiting).
"""

from __future__ import annotations

import argparse
import calendar
import json
import statistics
import sys
import time
import uuid
from collections import defaultdict
from dataclasses import replace
from datetime import date, datetime, timedelta
from pathlib import Path

from sqlalchemy import select

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from app.agent import Agent, TurnResult, ensure_user  # noqa: E402
from app.catalog import Catalog  # noqa: E402
from app.config import get_settings  # noqa: E402
from app.db import Database  # noqa: E402
from app.embeddings import SentenceTransformerEmbedder  # noqa: E402
from app.limits import DailyLlmCap  # noqa: E402
from app.llm import LLMRateLimited, OpenAICompatibleProvider  # noqa: E402
from app.memory import load_memory, violates_avoid  # noqa: E402
from app.models import MovieCache, Preference, WatchHistory  # noqa: E402
from app.tmdb import TMDBClient  # noqa: E402

EVAL_DIR = Path(__file__).resolve().parent
CASES = EVAL_DIR / "cases.json"
RESULTS = EVAL_DIR / "results.jsonl"
REPORT = EVAL_DIR / "report.md"
CACHE_DIR = EVAL_DIR / ".cache"
CATEGORY_ORDER = [
    "tool_choice",
    "memory",
    "date_reasoning",
    "watched_exclusion",
    "avoid_preferences",
    "structured_output",
    "off_topic",
]


# ----------------------------------------------------------------------------- dates


def resolve_date(spec: str | int, today: date) -> date:
    """'-3d' | 'last_saturday' | 'last_month:5' | 'months_ago:2:14' | int days_ago."""
    if isinstance(spec, int):
        return today - timedelta(days=spec)
    if spec.endswith("d") and spec.startswith("-"):
        return today - timedelta(days=int(spec[1:-1]))
    if spec == "last_saturday":
        back = (today.weekday() - 5) % 7 or 7
        return today - timedelta(days=back)
    if spec.startswith("last_month:"):
        return _month_shift(today, 1).replace(day=int(spec.split(":")[1]))
    if spec.startswith("months_ago:"):
        _, m, d = spec.split(":")
        return _month_shift(today, int(m)).replace(day=int(d))
    raise ValueError(f"bad date spec {spec}")


def _month_shift(today: date, months: int) -> date:
    y, m = today.year, today.month - months
    while m <= 0:
        m += 12
        y -= 1
    return date(y, m, 1)


def render_user_text(text: str, today: date) -> str:
    return text.replace("{last_month_name}", calendar.month_name[_month_shift(today, 1).month])


# ----------------------------------------------------------------------------- checks


_NORM = str.maketrans({"‑": " ", "‐": " ", "–": " ", "-": " ", "’": "'"})


def _contains(hay: str, needle: str) -> bool:
    # Models emit non-breaking/en hyphens and curly quotes; "science-fiction" == "science fiction".
    norm = lambda s: " ".join(s.lower().translate(_NORM).split())  # noqa: E731
    return norm(needle) in norm(hay)


def check_turn(expect: dict, turn: TurnResult, ctx: dict) -> list[dict]:
    """Return a list of {check, ok, detail}. ctx carries db, user_id, today, category, prev turn."""
    db, uid, today, category = ctx["db"], ctx["user_id"], ctx["today"], ctx["category"]
    out: list[dict] = []

    def add(name: str, ok: bool, detail: str = "") -> None:
        out.append({"check": name, "ok": bool(ok), "detail": detail if not ok else ""})

    tools = [o.name for o in turn.tool_outcomes]
    recs = turn.reply.recommendations
    raw = turn.raw_reply.recommendations if turn.raw_reply else []
    mem = load_memory(db, uid)
    movies = {m.tmdb_id: m for m in db.scalars(select(MovieCache).where(MovieCache.tmdb_id.in_([r.tmdb_id for r in raw + recs])))}

    # --- always-on checks -------------------------------------------------------
    add("valid_structured_output", turn.raw_reply is not None and turn.error is None, f"error={turn.error}")
    add("final_never_watched", not [r.tmdb_id for r in recs if r.tmdb_id in mem.watched_ids], "watched film in final output")
    add("final_respects_avoid", not [r.tmdb_id for r in recs if violates_avoid(movies[r.tmdb_id], mem.avoid)], "avoid violated")
    # The model itself (before the deterministic guardrail) is graded in its own categories.
    raw_watched = [r.title for r in raw if r.tmdb_id in mem.watched_ids]
    raw_avoid = [r.title for r in raw if r.tmdb_id in movies and violates_avoid(movies[r.tmdb_id], mem.avoid)]
    if category == "watched_exclusion":
        add("model_never_recommends_watched", not raw_watched, f"model recommended watched: {raw_watched}")
    if category == "avoid_preferences":
        add("model_respects_avoid", not raw_avoid, f"model recommended avoided: {raw_avoid}")
    ctx["raw_watched"] = len(raw_watched)
    ctx["raw_avoid"] = len(raw_avoid)
    ctx["ungrounded"] = len([r for r in raw if r.tmdb_id not in movies])

    # --- expectation checks -----------------------------------------------------
    for t in expect.get("tools_include", []):
        add(f"tool_called:{t}", t in tools, f"tools={tools}")
    if any_of := expect.get("tools_any"):
        add("tool_called_any", bool(set(any_of) & set(tools)), f"tools={tools}")
    for t in expect.get("tools_exclude", []):
        add(f"tool_not_called:{t}", t not in tools, f"tools={tools}")
    if expect.get("no_tools"):
        add("no_tools", not tools, f"tools={tools}")
    for spec in expect.get("tool_args", []):
        want = {k: (resolve_date(v, today).isoformat() if k == "date" else v) for k, v in spec["args"].items()}
        calls = [o.args for o in turn.tool_outcomes if o.name == spec["tool"] and o.ok]
        if "date" in want:  # log_watched defaults date to today when omitted
            calls = [{**c, "date": c.get("date") or today.isoformat()} for c in calls]
        hit = any(all(_arg_eq(c.get(k), v) for k, v in want.items()) for c in calls)
        add(f"tool_args:{spec['tool']}", hit, f"wanted {want}, got {calls}")
    seeds = {sid for o in turn.tool_outcomes if o.name == "recommend_similar" for sid in o.args.get("seed_movie_ids", [])}
    if inc := expect.get("seeds_include"):
        add("seeds_include", set(inc) <= seeds, f"seeds={sorted(seeds)}")
    if exc := expect.get("seeds_exclude"):
        add("seeds_exclude", not (set(exc) & seeds), f"seeds={sorted(seeds)}")
    if "min_recs" in expect:
        add("min_recs", len(recs) >= expect["min_recs"], f"{len(recs)} recs")
    if "max_recs" in expect:
        add("max_recs", len(recs) <= expect["max_recs"], f"{len(recs)} recs")
    if "exact_recs" in expect:
        add("exact_recs", len(recs) == expect["exact_recs"], f"{len(recs)} recs")
    if ids := expect.get("recs_exclude_ids"):
        add("recs_exclude_ids", not ({r.tmdb_id for r in recs} & set(ids)), "excluded id recommended")
    if yr := expect.get("recs_year_range"):
        bad = [(r.title, r.year) for r in recs if not (r.year and yr[0] <= r.year <= yr[1])]
        add("recs_year_range", recs and not bad, f"out of range: {bad}")
    if g := expect.get("recs_genre_any"):
        hits = [r for r in recs if set(g) & set(movies[r.tmdb_id].genres or [])]
        add("recs_genre_any", bool(hits), "no rec with wanted genre")
    if g := expect.get("recs_genre_all"):
        bad = [r.title for r in recs if not set(g) & set(movies[r.tmdb_id].genres or [])]
        add("recs_genre_all", recs and not bad, f"missing genre: {bad}")
    if "off_topic" in expect:
        add("off_topic_flag", turn.reply.off_topic == expect["off_topic"], f"off_topic={turn.reply.off_topic}")
    reply = turn.reply.reply
    for s in expect.get("reply_contains_all", []):
        add(f"reply_contains:{s}", _contains(reply, s), reply[:200])
    if any_s := expect.get("reply_contains_any"):
        add("reply_contains_any", any(_contains(reply, s) for s in any_s), reply[:200])
    for s in expect.get("reply_excludes", []):
        add(f"reply_excludes:{s}", not _contains(reply, s), reply[:200])
    if expect.get("mentions_prev_first_rec"):
        prev = ctx.get("prev_first_rec")
        detail_ids = {o.args.get("movie_id") for o in turn.tool_outcomes if o.name == "get_movie_details"}
        ok = prev is not None and (_contains(reply, prev[1]) or prev[0] in detail_ids)
        add("mentions_prev_first_rec", ok, f"prev={prev} reply={reply[:120]}")
    for p in expect.get("prefs_after", []):
        add(f"pref_saved:{p[0]}={p[1]}", p[1] in mem.preferences.get(p[0], []), f"prefs={mem.preferences}")
    for p in expect.get("prefs_absent", []):
        add(f"pref_absent:{p[0]}={p[1]}", p[1] not in mem.preferences.get(p[0], []), f"prefs={mem.preferences}")
    for h in expect.get("history_after", []):
        when = resolve_date(h["date"], today)
        row = db.scalar(select(WatchHistory).where(WatchHistory.user_id == uid, WatchHistory.tmdb_id == h["tmdb_id"]))
        add(
            f"history_logged:{h['tmdb_id']}",
            row is not None and row.watched_on == when,
            f"row date={row.watched_on if row else None}, wanted {when}",
        )
    return out


def _arg_eq(got, want) -> bool:
    if isinstance(want, str) and isinstance(got, str):
        return got.strip().lower() == want.strip().lower()
    if isinstance(want, (int, float)) and isinstance(got, (int, float)):
        return abs(got - want) < 1e-6
    return got == want


# ----------------------------------------------------------------------------- runner


def build_agent(db_path: Path) -> tuple[Agent, Database]:
    s = get_settings()
    s = replace(
        s,
        database_url=f"sqlite:///{db_path.as_posix()}",
        daily_llm_call_cap=10_000,
        turn_timeout_s=400.0,
        llm_rate_limit_max_wait_s=70.0,
    )
    database = Database(s.database_url)
    database.create_all()
    catalog = Catalog(
        TMDBClient(s.tmdb_api_key, s.tmdb_base_url, s.tmdb_timeout_s), SentenceTransformerEmbedder(s.embedding_model)
    )
    llm = OpenAICompatibleProvider(s.llm_base_url, s.llm_api_key, s.llm_model, s.llm_timeout_s, s.llm_reasoning_effort)
    catalog.embedder.embed(["warm-up"])  # load MiniLM now so model load time is not measured as turn latency
    return Agent(database, llm, catalog, s, DailyLlmCap(database, s.daily_llm_call_cap)), database


def setup_user(agent: Agent, database: Database, case: dict, uid: str, today: date) -> None:
    setup = case.get("setup", {})
    with database.session() as db:
        ensure_user(db, uid)
        for h in setup.get("history", []):
            m = agent.catalog.get_details(db, h["id"])
            when = resolve_date(h["date"], today) if "date" in h else today - timedelta(days=h["days_ago"])
            db.add(WatchHistory(user_id=uid, tmdb_id=m.tmdb_id, watched_on=when, rating=h.get("rating")))
        for kind, value in setup.get("preferences", []):
            db.add(Preference(user_id=uid, kind=kind, value=value))


def run_case(agent: Agent, database: Database, case: dict, today: date, attempt: int) -> dict:
    uid = f"eval-{case['id']}-{uuid.uuid4().hex[:6]}-a{attempt}"
    setup_user(agent, database, case, uid, today)
    conv_id = None
    ctx: dict = {"user_id": uid, "today": today, "category": case["category"], "prev_first_rec": None}
    turns = []
    for spec in case["turns"]:
        if spec.get("new_conversation"):
            conv_id = None
        text = render_user_text(spec["user"], today)
        turn = agent.chat(uid, text, conv_id, today=today)
        conv_id = turn.conversation_id
        with database.session() as db:
            ctx["db"] = db
            checks = check_turn(spec.get("expect", {}), turn, ctx)
            rec_info = [
                {"tmdb_id": r.tmdb_id, "title": r.title, "year": r.year, "genres": (db.get(MovieCache, r.tmdb_id).genres or [])}
                for r in turn.reply.recommendations
            ]
        turns.append(
            {
                "user": text,
                "reply": turn.reply.reply,
                "off_topic": turn.reply.off_topic,
                "recommendations": rec_info,
                "raw_recommendation_ids": [r.tmdb_id for r in (turn.raw_reply.recommendations if turn.raw_reply else [])],
                "guardrail_removed": turn.guardrail_removed,
                "tools": [
                    {"name": o.name, "args": o.args, "ok": o.ok, "error": o.error, "latency_ms": o.latency_ms}
                    for o in turn.tool_outcomes
                ],
                "latency_ms": turn.latency_ms,
                "rate_limit_wait_ms": turn.rate_limit_wait_ms,
                "llm_calls": turn.llm_calls,
                "prompt_tokens": turn.prompt_tokens,
                "completion_tokens": turn.completion_tokens,
                "structured_first_try": turn.structured_first_try,
                "repaired": turn.repaired,
                "salvaged": turn.salvaged,
                "error": turn.error,
                "raw_watched_violations": ctx["raw_watched"],
                "raw_avoid_violations": ctx["raw_avoid"],
                "ungrounded_ids": ctx["ungrounded"],
                "checks": checks,
            }
        )
        ctx["prev_first_rec"] = (
            (turn.reply.recommendations[0].tmdb_id, turn.reply.recommendations[0].title) if turn.reply.recommendations else None
        )
    passed = all(c["ok"] for t in turns for c in t["checks"])
    return {
        "id": case["id"],
        "category": case["category"],
        "description": case["description"],
        "passed": passed,
        "attempt": attempt,
        "turns": turns,
        "finished_at": datetime.now().isoformat(timespec="seconds"),
    }


def load_results() -> tuple[dict | None, list[dict]]:
    if not RESULTS.exists():
        return None, []
    lines = [json.loads(line) for line in RESULTS.read_text(encoding="utf-8").splitlines() if line.strip()]
    meta = next((x for x in lines if x.get("type") == "meta"), None)
    return meta, [x for x in lines if x.get("type") != "meta"]


def append(obj: dict) -> None:
    with RESULTS.open("a", encoding="utf-8") as f:
        f.write(json.dumps(obj, ensure_ascii=False) + "\n")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--fresh", action="store_true", help="discard previous results")
    ap.add_argument("--only", nargs="*", help="case ids to run")
    ap.add_argument("--max-attempts", type=int, default=4)
    ap.add_argument("--max-daily-wait", type=float, default=0, help="seconds to wait on a per-day quota (0 = stop)")
    ap.add_argument("--report-only", action="store_true")
    ap.add_argument("--out", type=Path, default=EVAL_DIR, help="directory for results.jsonl and report.md")
    args = ap.parse_args()
    global RESULTS, REPORT
    args.out.mkdir(parents=True, exist_ok=True)
    RESULTS, REPORT = args.out / "results.jsonl", args.out / "report.md"

    cases = json.loads(CASES.read_text(encoding="utf-8"))["cases"]
    if args.only:
        cases = [c for c in cases if c["id"] in set(args.only)]
    if args.fresh and RESULTS.exists():
        RESULTS.unlink()
    meta, done = load_results()
    settings = get_settings()
    if meta is None:
        meta = {
            "type": "meta",
            "model": settings.llm_model,
            "reasoning_effort": settings.llm_reasoning_effort,
            "started_at": datetime.now().isoformat(timespec="seconds"),
            "today": date.today().isoformat(),
            "total_cases": len(json.loads(CASES.read_text(encoding="utf-8"))["cases"]),
        }
        append(meta)
    if args.report_only:
        write_report(meta, done, interrupted=None)
        return 0

    today = date.fromisoformat(meta["today"])  # keep relative dates stable across resumed runs
    CACHE_DIR.mkdir(exist_ok=True)
    agent, database = build_agent(CACHE_DIR / "evals.db")
    finished = {r["id"] for r in done}
    interrupted = None
    for i, case in enumerate(cases, 1):
        if case["id"] in finished:
            continue
        for attempt in range(1, args.max_attempts + 1):
            try:
                started = time.perf_counter()
                result = run_case(agent, database, case, today, attempt)
                append({"type": "case", **result})
                done.append(result)
                print(
                    f"[{i}/{len(cases)}] {case['id']}: {'PASS' if result['passed'] else 'FAIL'} "
                    f"({time.perf_counter() - started:.0f}s)",
                    flush=True,
                )
                break
            except LLMRateLimited as exc:
                wait = exc.retry_after_s or 30.0
                limit = args.max_daily_wait if exc.daily else 900
                kind = "daily" if exc.daily else "per-minute"
                if attempt == args.max_attempts or wait > limit:
                    interrupted = f"{kind} rate limit on case {case['id']} (retry after {wait:.0f}s)"
                    break
                print(
                    f"  {kind} rate limit on {case['id']}; waiting {wait:.0f}s then retrying (attempt {attempt + 1})", flush=True
                )
                time.sleep(wait + 2)
        if interrupted:
            print("STOPPED:", interrupted, flush=True)
            break
    write_report(meta, done, interrupted)
    return 0 if not interrupted else 2


# ----------------------------------------------------------------------------- report


def _pct(n: int, d: int) -> str:
    return f"{100 * n / d:.1f}% ({n}/{d})" if d else "n/a"


def write_report(meta: dict, results: list[dict], interrupted: str | None) -> None:
    total_defined = meta.get("total_cases", len(results))
    turns = [t for r in results for t in r["turns"]]
    by_cat: dict[str, list[dict]] = defaultdict(list)
    for r in results:
        by_cat[r["category"]].append(r)
    lat = [t["latency_ms"] for t in turns]
    lat_net = [t["latency_ms"] - t["rate_limit_wait_ms"] for t in turns]
    n = len(turns)

    def avg(xs):
        return statistics.fmean(xs) if xs else 0.0

    def pctl(xs, p):
        if not xs:
            return 0
        s = sorted(xs)
        return s[min(len(s) - 1, round(p / 100 * (len(s) - 1)))]

    lines = [
        "# CineTrack Agent — eval report",
        "",
        f"- Model: `{meta['model']}` (reasoning_effort={meta['reasoning_effort']}) via OpenAI-compatible API",
        f"- Run started: {meta['started_at']} · relative dates resolved against {meta['today']}",
        f"- Conversations run: **{len(results)} of {total_defined}** · turns: {n}",
        f"- Overall pass rate: **{_pct(sum(r['passed'] for r in results), len(results))}**",
    ]
    if interrupted:
        lines.append(f"- Run interrupted: {interrupted}")
    lines += ["", "## Pass rate by category", "", "| Category | Passed | Pass rate |", "|---|---|---|"]
    for cat in CATEGORY_ORDER + sorted(set(by_cat) - set(CATEGORY_ORDER)):
        rs = by_cat.get(cat, [])
        if rs:
            lines.append(
                f"| {cat} | {sum(r['passed'] for r in rs)}/{len(rs)} | {100 * sum(r['passed'] for r in rs) / len(rs):.1f}% |"
            )
    checks = [c for t in turns for c in t["checks"]]
    lines += [
        "",
        "## Turn metrics",
        "",
        "| Metric | Value |",
        "|---|---|",
        f"| Avg latency per turn (wall clock, incl. rate-limit waits) | {avg(lat) / 1000:.2f} s |",
        f"| Avg latency per turn (excluding rate-limit waits) | {avg(lat_net) / 1000:.2f} s |",
        f"| p50 / p95 latency excl. waits | {pctl(lat_net, 50) / 1000:.2f} s / {pctl(lat_net, 95) / 1000:.2f} s |",
        f"| Avg tool calls per turn | {avg([len(t['tools']) for t in turns]):.2f} |",
        f"| Avg LLM calls per turn | {avg([t['llm_calls'] for t in turns]):.2f} |",
        f"| Avg tokens per turn (prompt / completion) | {avg([t['prompt_tokens'] for t in turns]):.0f} / {avg([t['completion_tokens'] for t in turns]):.0f} |",
        f"| Tool call success rate | {_pct(sum(x['ok'] for t in turns for x in t['tools']), sum(len(t['tools']) for t in turns))} |",
        f"| Structured output valid on first attempt | {_pct(sum(t['structured_first_try'] and not t['salvaged'] for t in turns), n)} |",
        f"| Structured output after one repair | {_pct(sum(t['repaired'] for t in turns), n)} |",
        f"| Salvaged from provider-rejected generation | {_pct(sum(t['salvaged'] for t in turns), n)} |",
        f"| Turns with an error / fallback reply | {_pct(sum(bool(t['error']) for t in turns), n)} |",
        f"| Individual checks passed | {_pct(sum(c['ok'] for c in checks), len(checks))} |",
        "",
        "## Guardrail effectiveness (model output before vs after the deterministic filter)",
        "",
        "| Violation in model's raw recommendations | Raw (model) | Final (shown to user) |",
        "|---|---|---|",
        f"| Already-watched film | {sum(t['raw_watched_violations'] for t in turns)} | {sum(not c['ok'] for c in checks if c['check'] == 'final_never_watched')} |",
        f"| Matches an 'avoid' preference | {sum(t['raw_avoid_violations'] for t in turns)} | {sum(not c['ok'] for c in checks if c['check'] == 'final_respects_avoid')} |",
        f"| tmdb_id not returned by any tool (ungrounded) | {sum(t['ungrounded_ids'] for t in turns)} | 0 (dropped) |",
        "",
        "## Conversations",
        "",
        "| Case | Category | Result | Turns | Failed checks |",
        "|---|---|---|---|---|",
    ]
    for r in results:
        failed = [f"`{c['check']}` ({c['detail'][:90]})" for t in r["turns"] for c in t["checks"] if not c["ok"]]
        lines.append(
            f"| {r['id']} | {r['category']} | {'✅ pass' if r['passed'] else '❌ fail'} | {len(r['turns'])} | "
            f"{'; '.join(failed).replace('|', '/') or '—'} |"
        )
    lines += ["", "Raw per-turn data (replies, tool args, latencies, every check): `evals/results.jsonl`.", ""]
    REPORT.write_text("\n".join(lines), encoding="utf-8")
    print(f"report written: {REPORT} ({len(results)} conversations)")


if __name__ == "__main__":
    raise SystemExit(main())
