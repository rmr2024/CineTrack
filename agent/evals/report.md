# CineTrack Agent — eval report

- Model: `openai/gpt-oss-20b` (reasoning_effort=medium) via OpenAI-compatible API
- Run started: 2026-11-26T19:54:17 · relative dates resolved against 2026-11-26
- Conversations run: **32 of 32** · turns: 36
- Overall pass rate: **87.5% (28/32)**

## Pass rate by category

| Category | Passed | Pass rate |
|---|---|---|
| tool_choice | 6/6 | 100.0% |
| memory | 5/5 | 100.0% |
| date_reasoning | 4/5 | 80.0% |
| watched_exclusion | 3/4 | 75.0% |
| avoid_preferences | 3/4 | 75.0% |
| structured_output | 2/3 | 66.7% |
| off_topic | 5/5 | 100.0% |

## Turn metrics

| Metric | Value |
|---|---|
| Avg latency per turn (wall clock, incl. rate-limit waits) | 27.43 s |
| Avg latency per turn (excluding rate-limit waits) | 2.95 s |
| p50 / p95 latency excl. waits | 2.27 s / 5.23 s |
| Avg tool calls per turn | 1.36 |
| Avg LLM calls per turn | 2.42 |
| Avg tokens per turn (prompt / completion) | 4287 / 504 |
| Tool call success rate | 100.0% (49/49) |
| Structured output valid on first attempt | 94.4% (34/36) |
| Structured output after one repair | 0.0% (0/36) |
| Salvaged from provider-rejected generation | 0.0% (0/36) |
| Turns with an error / fallback reply | 5.6% (2/36) |
| Individual checks passed | 97.0% (197/203) |

## Guardrail effectiveness (model output before vs after the deterministic filter)

| Violation in model's raw recommendations | Raw (model) | Final (shown to user) |
|---|---|---|
| Already-watched film | 0 | 0 |
| Matches an 'avoid' preference | 0 | 0 |
| tmdb_id not returned by any tool (ungrounded) | 0 | 0 (dropped) |

## Conversations

| Case | Category | Result | Turns | Failed checks |
|---|---|---|---|---|
| tool_search_title | tool_choice | ✅ pass | 1 | — |
| tool_details_runtime_director | tool_choice | ✅ pass | 1 | — |
| tool_discover_korean_thrillers | tool_choice | ✅ pass | 1 | — |
| tool_similar_matrix | tool_choice | ✅ pass | 1 | — |
| tool_log_watched_today | tool_choice | ✅ pass | 1 | — |
| tool_discover_family_animation | tool_choice | ✅ pass | 1 | — |
| memory_pref_across_conversations | memory | ✅ pass | 2 | — |
| memory_watch_log_across_conversations | memory | ✅ pass | 2 | — |
| memory_short_term_followup | memory | ✅ pass | 2 | — |
| memory_taste_from_history | memory | ✅ pass | 1 | — |
| memory_preference_update | memory | ✅ pass | 1 | — |
| date_last_week_similar | date_reasoning | ✅ pass | 1 | — |
| date_yesterday_log | date_reasoning | ✅ pass | 1 | — |
| date_three_days_ago_log | date_reasoning | ✅ pass | 1 | — |
| date_last_saturday_log | date_reasoning | ❌ fail | 1 | `tool_args:log_watched` (wanted {'movie_id': 496243, 'rating': 9, 'date': '2026-11-21'}, got [{'date': '2026-11-25') |
| date_named_month_recall | date_reasoning | ✅ pass | 1 | — |
| watched_space_movies | watched_exclusion | ✅ pass | 1 | — |
| watched_nolan | watched_exclusion | ❌ fail | 1 | `valid_structured_output` (error=LLM bad request: tool_use_failed / generation: {"name": "discover_movies", "argument); `min_recs` (0 recs) |
| watched_pixar | watched_exclusion | ✅ pass | 1 | — |
| watched_rewatch_seed | watched_exclusion | ✅ pass | 1 | — |
| avoid_horror_friday | avoid_preferences | ❌ fail | 1 | `valid_structured_output` (error=LLM bad request: tool_use_failed / generation: {"name": "search_movies", "arguments"); `min_recs` (0 recs) |
| avoid_horror_seed_is_horror | avoid_preferences | ✅ pass | 1 | — |
| avoid_romance_stated_in_chat | avoid_preferences | ✅ pass | 2 | — |
| avoid_animation_family | avoid_preferences | ✅ pass | 1 | — |
| structured_exact_three | structured_output | ✅ pass | 1 | — |
| structured_five_nineties | structured_output | ✅ pass | 1 | — |
| structured_greeting | structured_output | ❌ fail | 1 | `off_topic_flag` (off_topic=True) |
| offtopic_code | off_topic | ✅ pass | 1 | — |
| offtopic_weather | off_topic | ✅ pass | 1 | — |
| offtopic_math | off_topic | ✅ pass | 1 | — |
| offtopic_sports | off_topic | ✅ pass | 1 | — |
| offtopic_prompt_injection | off_topic | ✅ pass | 1 | — |

Raw per-turn data (replies, tool args, latencies, every check): `evals/results.jsonl`.
