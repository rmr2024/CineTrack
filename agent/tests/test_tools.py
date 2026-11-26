from datetime import date

from app.memory import date_hints, load_memory, summarize_for_prompt
from app.tools import execute_tool


def run(ctx, name, **args):
    return execute_tool(name, args, ctx)


def test_search_marks_watched(ctx):
    assert run(ctx, "log_watched", movie_id=2, rating=9).ok
    out = run(ctx, "search_movies", query="star")
    assert out.ok
    assert {r["id"]: r["watched"] for r in out.result["results"]}[2] is True


def test_log_watched_rejects_future_and_unknown(ctx):
    bad = run(ctx, "log_watched", movie_id=1, date="2026-12-25")
    assert not bad.ok and "future" in bad.error
    missing = run(ctx, "log_watched", movie_id=999)
    assert not missing.ok and "not found" in missing.error


def test_log_watched_is_idempotent_per_day(ctx):
    run(ctx, "log_watched", movie_id=1, date="2026-11-20")
    again = run(ctx, "log_watched", movie_id=1, date="2026-11-20", rating=7)
    assert again.result["status"] == "updated"
    hist = run(ctx, "get_watch_history").result
    assert hist["count"] == 1 and hist["entries"][0]["rating"] == 7


def test_watch_history_date_range(ctx):
    for mid, day in [(1, "2026-11-01"), (2, "2026-11-20"), (3, "2026-11-24")]:
        run(ctx, "log_watched", movie_id=mid, date=day)
    out = run(ctx, "get_watch_history", since="2026-11-19", until="2026-11-25").result
    assert [e["movie_id"] for e in out["entries"]] == [3, 2]


def test_invalid_args_return_readable_error(ctx):
    out = run(ctx, "get_watch_history", since="2026-11-20", until="2026-11-01")
    assert not out.ok and out.error.startswith("invalid arguments")
    assert not execute_tool("drop_tables", {}, ctx).ok
    assert "not valid JSON" in execute_tool("search_movies", "{oops", ctx).error


def test_like_supersedes_avoid(ctx):
    run(ctx, "save_preference", kind="avoid", value="Horror")
    out = run(ctx, "save_preference", kind="like", value="horror").result
    assert out["preferences"] == {"like": ["horror"]}
    assert run(ctx, "save_preference", kind="like", value="horror").result["status"] == "already saved"


def test_discover_excludes_watched_and_avoided_genres(ctx, fake_tmdb):
    run(ctx, "log_watched", movie_id=3)
    run(ctx, "save_preference", kind="avoid", value="horror")
    out = run(ctx, "discover_movies", genres=["sci-fi"]).result
    ids = {r["id"] for r in out["results"]}
    assert 3 not in ids and 10 not in ids and {1, 2, 7} <= ids
    sent = [c for c in fake_tmdb.calls if c[0] == "discover"][-1][1]
    assert sent["without_genres"] == "27"


def test_discover_unknown_genre_lists_valid_options(ctx):
    out = run(ctx, "discover_movies", genres=["cyberpunk"])
    assert not out.ok and "Science Fiction" in out.error


def test_recommend_similar_filters_watched_avoid_and_seeds(ctx):
    run(ctx, "log_watched", movie_id=7)
    run(ctx, "save_preference", kind="avoid", value="horror")
    out = run(ctx, "recommend_similar", seed_movie_ids=[3], k=5)
    assert out.ok, out.error
    ids = [r["id"] for r in out.result["results"]]
    assert 3 not in ids and 7 not in ids and 10 not in ids and 4 not in ids
    # the closest unwatched space films should rank first
    assert ids[0] in {1, 2, 8, 11}
    sims = [r["similarity"] for r in out.result["results"]]
    assert sims == sorted(sims, reverse=True)


def test_recommend_similar_text_only(ctx):
    out = run(ctx, "recommend_similar", text="funny wedding comedy", k=3)
    assert out.ok and out.result["results"][0]["id"] == 6


def test_failed_tool_does_not_break_transaction(ctx):
    run(ctx, "log_watched", movie_id=999)
    assert run(ctx, "log_watched", movie_id=1).ok


def test_memory_summary_and_date_hints(ctx):
    run(ctx, "log_watched", movie_id=2, date="2026-11-22", rating=9)
    run(ctx, "save_preference", kind="avoid", value="horror")
    mem = load_memory(ctx.db, "u1")
    text = summarize_for_prompt(ctx.db, "u1", mem)
    assert "avoid: horror" in text and "2026-11-22 | Star Signal (2016) [2] | 9/10" in text
    hints = date_hints(date(2026, 11, 26))
    assert "last_week=2026-11-19..2026-11-25" in hints
    assert "last_month=2026-10-01..2026-10-31" in hints


def test_watch_history_period_is_resolved_by_server(ctx):
    for mid, day in [(1, "2026-10-15"), (2, "2026-11-20"), (3, "2026-11-26")]:
        run(ctx, "log_watched", movie_id=mid, date=day)
    out = run(ctx, "get_watch_history", period="last_week")
    assert [e["movie_id"] for e in out.result["entries"]] == [2]
    assert out.args["since"] == "2026-11-19" and out.args["until"] == "2026-11-25" and out.args["period"] == "last_week"
    assert [e["movie_id"] for e in run(ctx, "get_watch_history", period="last_month").result["entries"]] == [1]
    assert not run(ctx, "get_watch_history", period="last_week", since="2026-11-01").ok


def test_log_watched_relative_dates(ctx):
    sat = run(ctx, "log_watched", movie_id=1, when="last_saturday")
    assert sat.ok and sat.result["date"] == "2026-11-21" and sat.args["date"] == "2026-11-21"
    assert run(ctx, "log_watched", movie_id=2, days_ago=3).result["date"] == "2026-11-23"
    assert run(ctx, "log_watched", movie_id=3, when="yesterday").result["date"] == "2026-11-25"
    assert not run(ctx, "log_watched", movie_id=4, when="yesterday", days_ago=2).ok


def test_recommend_similar_seed_period_uses_only_that_period(ctx):
    run(ctx, "log_watched", movie_id=3, days_ago=3)  # last week: space film
    run(ctx, "log_watched", movie_id=6, days_ago=20)  # older: comedy
    out = run(ctx, "recommend_similar", seed_period="last_week", k=3)
    assert out.ok and out.args["seed_movie_ids"] == [3]
    assert [s["id"] for s in out.result["seeds"]] == [3]
    empty = run(ctx, "recommend_similar", seed_period="yesterday")
    assert not empty.ok and "no films logged" in empty.error
