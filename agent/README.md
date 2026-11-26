# CineTrack Agent

A conversational movie-recommendation agent that lives next to the CineTrack Flutter app. You chat with it in plain
language: "I watched Arrival last Saturday, 9/10", "I can't stand horror", "recommend something like what I watched
last week". The agent decides which tools to call against TMDB and its own database, remembers your taste across
conversations, ranks candidates with sentence embeddings, and returns recommendations as validated JSON. The UI shows
them as cards with thumbs up/down.

**Stack:** Python 3.11, FastAPI, SQLAlchemy 2 (SQLite locally, Postgres via `DATABASE_URL`), Pydantic v2,
sentence-transformers `all-MiniLM-L6-v2`, an OpenAI-compatible LLM API (Groq, `openai/gpt-oss-120b`) with
function calling, and a plain HTML/JS mobile chat UI.

<!-- SCREENSHOTS -->

## What it does

| Capability | How |
|---|---|
| **Tool use** | 7 typed tools: `search_movies`, `get_movie_details`, `discover_movies`, `get_watch_history`, `log_watched`, `save_preference`, `recommend_similar`. Each has a Pydantic argument model (`extra="forbid"`, ranges, cross-field validators). The JSON schema sent to the LLM is generated from that model, and invalid arguments come back to the model as a readable error it can correct. |
| **Structured output** | The final answer is a forced `respond` function call whose arguments are validated against `AgentReply` (`reply`, `recommendations[{title, tmdb_id, year, reason, confidence}]`, `off_topic`). On validation failure the agent sends one repair round-trip. If the provider rejects a generation, the agent salvages it when it is still a valid reply. |
| **Long-term memory** | Preferences (`like`/`avoid`/`language`/`min_year`) and watch history (with dates and ratings) are summarised into the system prompt on every turn. Older history is available through `get_watch_history(since, until)`. |
| **Short-term memory** | The last `SHORT_TERM_MESSAGES` (default 10) messages of the conversation are replayed. |
| **Date reasoning** | The prompt carries today's date and resolved anchors ("last week" = the 7 days before today). The browser sends its local date so "yesterday" matches the user's time zone. |
| **Embeddings** | Each cached TMDB film is embedded once (title, genres, overview) with MiniLM and stored as float32 bytes. `recommend_similar` averages the seed and/or text vectors, scores the cached pool by cosine similarity, adds small boosts for liked genres, language and rating, and filters out watched films, avoided preferences, thumbs-downed titles and obscure films. |
| **Guardrails** | A deterministic check runs after the model. It drops recommendations whose `tmdb_id` never came from a tool (ungrounded), that the user has watched, that match an avoid preference, or that the user disliked. It also replaces titles and years with TMDB's values. The eval report shows violations before and after this filter. |
| **Limits** | Per-user sliding-window rate limit, max tool calls and LLM calls per turn, a turn deadline, LLM/TMDB timeouts, a global daily LLM-call cap (DB-backed), and bounded backoff on provider per-minute rate limits. |
| **Privacy** | Users are identified by an anonymous random cookie ID only. The UI has a privacy note and a "Delete my data" button (`DELETE /api/me`) that removes every row tied to that ID. |
| **Admin** | `/admin/stats` (HTTP Basic, user `admin`, password from `ADMIN_PASSWORD`) shows users, daily and weekly active users, returning users, thumbs-up rate, average/p50/p95 latency, tool calls per turn, per-tool success rate and latency, and LLM calls today against the cap. |

## Architecture

```mermaid
flowchart LR
    UI["Chat UI<br/>(HTML/JS, mobile)"] -- "POST /api/chat<br/>cookie ct_uid" --> API["FastAPI<br/>rate limit · cookie ID"]
    API --> AG["Agent loop<br/>app/agent.py"]
    AG -- "system prompt =<br/>dates + memory summary<br/>+ last N messages" --> LLM["LLMProvider<br/>(OpenAI-compatible: Groq)"]
    LLM -- "tool_calls" --> AG
    AG -- "validate args<br/>(Pydantic)" --> TOOLS["Tools<br/>app/tools.py"]
    TOOLS --> TMDB[("TMDB API")]
    TOOLS --> CAT["Catalog + Embeddings<br/>MiniLM-L6-v2"]
    CAT --> DB[("SQLite / Postgres<br/>movie_cache · watch_history<br/>preferences · messages<br/>tool_calls · recommendations")]
    TOOLS --> DB
    AG -- "respond(AgentReply)" --> GR["Guardrails<br/>grounded · not watched ·<br/>not avoided"]
    GR --> DB
    GR --> API
    ADMIN["/admin/stats"] --> DB
```

One turn works like this:

1. Build the system prompt: rules, date anchors, preferences and the most recent watch history.
2. Replay the last N messages.
3. Call the LLM with the 7 tools plus `respond`.
4. Execute any tool calls, each validated and logged to `tool_calls` with latency and success, and feed the results
   back. This repeats until the model calls `respond`, or a budget or deadline forces `respond` through `tool_choice`.
5. Validate the reply with Pydantic and apply the guardrails.
6. Persist the messages and recommendation cards.

The database transaction is committed before every LLM call, so no transaction is held open across network I/O.

Schema, ER diagram and the reason for every index: [docs/SCHEMA.md](docs/SCHEMA.md).

```
agent/
  app/
    main.py        FastAPI app, cookie identity, chat/feedback/me, admin stats
    agent.py       agent loop, respond tool, repair/salvage, guardrails, persistence
    tools.py       typed tools and registry (schema generation, validation, execution)
    schemas.py     Pydantic tool args, AgentReply, API models
    memory.py      long-term summary, short-term window, date anchors, avoid matching
    catalog.py     movie_cache upserts and embedding maintenance
    embeddings.py  MiniLM embedder (+ deterministic hashing embedder for tests)
    llm.py         LLMProvider protocol, OpenAI-compatible provider, scripted test provider
    tmdb.py        TMDB client (retries, TTL cache), genre map
    limits.py      rate limiter, daily LLM cap
    models.py      SQLAlchemy tables
    static/        chat UI
  evals/           cases.json, run_evals.py, report.md, results.jsonl
  tests/           pytest (TMDB + LLM mocked)
  docs/SCHEMA.md
```

## How it fits with the Flutter app

The Flutter app is unchanged and still works fully offline-first: it keeps its diary and wishlist in Hive and calls
TMDB directly. The agent is a separate backend in the same repo. It reuses the same TMDB key from the repo-root `.env`
and the app's dark palette (`#0B0B0D`, `#E50914`, `#8B5CF6`). Nothing connects them yet. The planned integration is:

- A chat screen in Flutter that calls `POST /api/chat` and renders the returned `recommendations` JSON as native cards.
  The response is already typed, so it maps directly onto a Dart model.
- Diary sync: when the user marks a film watched in Flutter, the app posts it to the agent. That is the same operation
  as the `log_watched` tool, so the agent's memory matches the app's diary.

## Setup

```bash
cd agent
uv venv --python 3.11 .venv          # or: python3.11 -m venv .venv
uv pip install --python .venv torch==2.5.1 --index-url https://download.pytorch.org/whl/cpu
uv pip install --python .venv -r requirements-dev.txt
```

Configuration: the agent reads the repo-root `.env` (`TMDB_API_KEY`, `OPENAI_BASE_URL`, `OPENAI_API_KEY`,
`LLM_MODEL`) and then `agent/.env` for agent-only settings such as `ADMIN_PASSWORD`. Every option is listed in
[.env.example](.env.example).

```bash
.venv/Scripts/python -m uvicorn app.main:get_app --factory --reload   # Windows; use .venv/bin/python on macOS/Linux
# open http://127.0.0.1:8000  ·  admin: http://127.0.0.1:8000/admin/stats (user "admin")
```

Tests (no network; TMDB, the LLM and the embedder are faked):

```bash
.venv/Scripts/python -m pytest -q
```

Docker:

```bash
docker build -t cinetrack-agent .
docker run -p 8000:8000 --env-file ../.env -e ADMIN_PASSWORD=change-me -v cinetrack-data:/data cinetrack-agent
```

Deployment: [render.yaml](render.yaml) is a Render Blueprint (Docker web service + Postgres). It is not deployed.
CI: [.github/workflows/agent-ci.yml](../.github/workflows/agent-ci.yml) runs ruff, pytest and a Docker build, and only
for changes under `agent/`.

## Evals

<!-- EVALS -->

## Privacy

- Identity is a random UUID in an `HttpOnly`, `SameSite=Lax` cookie. Set `COOKIE_SECURE=true` behind HTTPS. No
  account, email or IP address is stored.
- Stored data: chat messages, logged films, preferences, recommendation feedback and tool-call logs.
- Chat text is sent to the configured LLM provider (Groq). Film lookups go to TMDB.
- "Delete my data" in the UI (or `DELETE /api/me`) deletes all of those rows and clears the cookie. Only the shared,
  non-personal TMDB movie cache remains.

## Attribution

This product uses the TMDB API but is not endorsed or certified by TMDB. Movie data and images ©
[TMDB](https://www.themoviedb.org/).
