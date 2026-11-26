# CineTrack Agent: database schema

SQLAlchemy 2.0 models live in [`app/models.py`](../app/models.py). The same schema runs on SQLite locally
and on Postgres when `DATABASE_URL` points at one. A unit test compiles every table and index to Postgres DDL.

```mermaid
erDiagram
    users ||--o{ conversations : has
    users ||--o{ messages : wrote
    users ||--o{ watch_history : logged
    users ||--o{ preferences : saved
    users ||--o{ tool_calls : triggered
    users ||--o{ recommendations : received
    conversations ||--o{ messages : contains
    conversations ||--o{ tool_calls : "made during"
    messages ||--o{ recommendations : "shown in"
    movie_cache ||--o{ watch_history : "watched film"

    users {
        string id PK "random UUID from the ct_uid cookie"
        datetime created_at
        datetime last_seen_at
    }
    conversations {
        int id PK
        string user_id FK
        datetime started_at
        datetime updated_at
    }
    messages {
        int id PK
        int conversation_id FK
        string user_id FK
        string role "user | assistant (CHECK)"
        text content "assistant = validated AgentReply JSON"
        int latency_ms "assistant turns only"
        int llm_calls
        int tool_call_count
        datetime created_at
    }
    watch_history {
        int id PK
        string user_id FK
        int tmdb_id FK
        date watched_on
        float rating "0-10 (CHECK)"
        datetime created_at
    }
    preferences {
        int id PK
        string user_id FK
        string kind "like | avoid | language | min_year (CHECK)"
        string value "normalised lower-case"
        datetime created_at
    }
    movie_cache {
        int tmdb_id PK
        string title
        int year
        text overview
        json genres
        string original_language
        string poster_path
        float vote_average
        int vote_count
        float popularity
        int runtime
        json details "directors, cast, tagline"
        blob embedding "384 x float32, L2-normalised"
        string embedding_model
        datetime fetched_at
    }
    tool_calls {
        int id PK
        string user_id FK
        int conversation_id FK
        string name
        json args
        int latency_ms
        bool success
        string error
        datetime created_at
    }
    recommendations {
        int id PK
        string user_id FK
        int message_id FK
        int tmdb_id
        string title
        int year
        text reason
        float confidence
        int feedback "+1 / -1 / null (CHECK)"
        datetime feedback_at
        datetime created_at
    }
    llm_usage {
        date day PK "UTC"
        int calls
    }
```

## Design notes

- **Users are anonymous.** The primary key is the random UUID stored in an `HttpOnly` cookie. No name, email or IP
  address is stored. Every user-owned table has `user_id` with `ON DELETE CASCADE`, and the "Delete my data" endpoint
  also deletes those rows one table at a time, so deletion works the same on both databases.
- **`messages` holds only the user text and the final assistant reply.** Tool traffic is stored separately in
  `tool_calls`. Short-term memory replays the last `SHORT_TERM_MESSAGES` rows. Each assistant row also stores that
  turn's latency, LLM-call count and tool-call count, so the admin page gets its metrics without a join.
- **`movie_cache` is shared by all users.** It holds TMDB metadata and the sentence embedding. TMDB data is public, so
  caching it once means fewer API calls and each film is embedded only once. `embedding_model` records which model
  produced the vector, so changing the model re-embeds rows lazily instead of mixing incompatible vector spaces.
- **Embeddings are stored as `float32` bytes.** Similarity is computed with numpy over the cached pool, which is
  thousands of rows at this scale. On Postgres the column could become a `pgvector` `vector(384)` with an HNSW index
  without changing the tool's interface.
- **`recommendations` is a separate table rather than JSON inside `messages`.** Thumbs up/down needs to address a
  single card. It also lets the agent exclude films a user gave thumbs-down, and the admin page reports the thumbs-up
  rate from it.
- **`llm_usage` is one row per UTC day.** It enforces the global daily LLM-call cap with an atomic
  `UPDATE … SET calls = calls + 1 WHERE calls < cap`.
- **Integrity is enforced in the database as well as in Pydantic.** CHECK constraints cover message role, rating range,
  preference kind and feedback value. Unique constraints stop duplicate preferences and duplicate same-day watch logs.

## Indexes and why each exists

| Index | Columns | Query it serves |
|---|---|---|
| `ix_conversations_user_updated` | `conversations(user_id, updated_at)` | Look up a user's conversations, most recent first (resume the latest chat). Ownership is checked on every turn. |
| `ix_messages_conversation_id` | `messages(conversation_id, id)` | Short-term memory: `WHERE conversation_id = ? ORDER BY id DESC LIMIT N` runs on every turn. The composite index answers it with an index range scan and no sort. |
| `ix_messages_user_created` | `messages(user_id, created_at)` | Admin DAU/WAU and returning-user counts (`role='user' AND created_at >= ?`, grouped by user), plus the per-user message count on `/api/me`. |
| `ix_watch_user_date` | `watch_history(user_id, watched_on)` | `get_watch_history(since, until)` for questions like "what did I watch last week". It is a range scan on the second column after an equality match on the first. It also gives the newest-first order for the memory summary. |
| `uq_watch_user_movie_day` (unique) | `watch_history(user_id, tmdb_id, watched_on)` | Makes `log_watched` idempotent: logging the same film twice on one day updates the rating instead of duplicating the row. It also answers the "has this user watched X" check. |
| `uq_pref_user_kind_value` (unique) | `preferences(user_id, kind, value)` | Stops the same preference being saved twice. Its `user_id` prefix also serves "load all preferences for this user", which runs on every turn. |
| `ix_movie_cache_embedding_model` | `movie_cache(embedding_model)` | `recommend_similar` loads the candidate pool with `WHERE embedding_model = ?`, which skips rows not yet embedded or embedded by a different model. |
| `ix_tool_calls_created_name` | `tool_calls(created_at, name)` | Admin per-tool stats over the last 7 days (`WHERE created_at >= ? GROUP BY name`). The time column comes first because the range filter is the selective part. |
| `ix_tool_calls_conversation` | `tool_calls(conversation_id)` | Debugging and tracing one conversation's tool calls. It also keeps `ON DELETE CASCADE` from conversations from needing a full scan. |
| `ix_recommendations_user_tmdb` | `recommendations(user_id, tmdb_id)` | Builds the per-user thumbs-down exclusion set (`user_id = ? AND feedback = -1`) on every turn. It also answers "was this film already recommended to this user". |
| `ix_recommendations_message` | `recommendations(message_id)` | Loads the cards for a message. It also covers the foreign key, so cascading deletes from `messages` don't scan the table. |

Not indexed on purpose: `movie_cache.title`. Title lookups go to TMDB search, which handles fuzzy matching and
typos, rather than to a local `LIKE` query. `users.last_seen_at` is also unindexed because activity metrics come from
`messages`.
