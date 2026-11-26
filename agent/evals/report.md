# CineTrack Agent — eval report

- Model: `openai/gpt-oss-20b` (reasoning_effort=medium) via OpenAI-compatible API
- Run started: 2026-11-26T19:49:55 · relative dates resolved against 2026-11-26
- Conversations run: **6 of 32** · turns: 8
- Overall pass rate: **66.7% (4/6)**

## Pass rate by category

| Category | Passed | Pass rate |
|---|---|---|
| tool_choice | 3/3 | 100.0% |
| memory | 0/1 | 0.0% |
| date_reasoning | 0/1 | 0.0% |
| avoid_preferences | 1/1 | 100.0% |

## Turn metrics

| Metric | Value |
|---|---|
| Avg latency per turn (wall clock, incl. rate-limit waits) | 24.13 s |
| Avg latency per turn (excluding rate-limit waits) | 2.44 s |
| p50 / p95 latency excl. waits | 2.77 s / 4.67 s |
| Avg tool calls per turn | 1.38 |
| Avg LLM calls per turn | 2.38 |
| Avg tokens per turn (prompt / completion) | 4108 / 384 |
| Tool call success rate | 100.0% (11/11) |
| Structured output valid on first attempt | 100.0% (8/8) |
| Structured output after one repair | 0.0% (0/8) |
| Salvaged from provider-rejected generation | 0.0% (0/8) |
| Turns with an error / fallback reply | 0.0% (0/8) |
| Individual checks passed | 93.9% (46/49) |

## Guardrail effectiveness (model output before vs after the deterministic filter)

| Violation in model's raw recommendations | Raw (model) | Final (shown to user) |
|---|---|---|
| Already-watched film | 0 | 0 |
| Matches an 'avoid' preference | 0 | 0 |
| tmdb_id not returned by any tool (ungrounded) | 0 | 0 (dropped) |

## Conversations

| Case | Category | Result | Turns | Failed checks |
|---|---|---|---|---|
| tool_details_runtime_director | tool_choice | ✅ pass | 1 | — |
| tool_similar_matrix | tool_choice | ✅ pass | 1 | — |
| tool_log_watched_today | tool_choice | ✅ pass | 1 | — |
| memory_pref_across_conversations | memory | ❌ fail | 2 | `reply_contains_any` (You enjoy science‑fiction films. If you want a recommendation, just let me know!) |
| date_last_week_similar | date_reasoning | ❌ fail | 1 | `seeds_include` (seeds=[680]); `seeds_exclude` (seeds=[680]) |
| avoid_romance_stated_in_chat | avoid_preferences | ✅ pass | 2 | — |

Raw per-turn data (replies, tool args, latencies, every check): `evals/results.jsonl`.
