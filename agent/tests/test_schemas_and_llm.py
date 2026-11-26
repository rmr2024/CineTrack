from datetime import date

import pytest
from pydantic import ValidationError

from app.agent import parse_reply
from app.llm import parse_retry_after
from app.schemas import (
    AgentReply,
    DiscoverMoviesArgs,
    GetWatchHistoryArgs,
    LogWatchedArgs,
    RecommendSimilarArgs,
    SavePreferenceArgs,
)
from app.tools import TOOLS


def test_watch_history_range_must_be_ordered():
    with pytest.raises(ValidationError):
        GetWatchHistoryArgs(since=date(2026, 11, 20), until=date(2026, 11, 1))


def test_log_watched_rating_bounds_and_unknown_keys():
    with pytest.raises(ValidationError):
        LogWatchedArgs(movie_id=1, rating=11)
    with pytest.raises(ValidationError):
        LogWatchedArgs.model_validate({"movie_id": 1, "stars": 5})  # extra="forbid"


def test_recommend_similar_requires_seed_or_text():
    with pytest.raises(ValidationError):
        RecommendSimilarArgs()
    assert RecommendSimilarArgs(text="space mystery").k == 5


def test_save_preference_normalises_and_validates():
    assert SavePreferenceArgs(kind="avoid", value="  Horror ").value == "horror"
    with pytest.raises(ValidationError):
        SavePreferenceArgs(kind="min_year", value="nineties")
    with pytest.raises(ValidationError):
        SavePreferenceArgs(kind="language", value="Korean")


def test_discover_year_order():
    with pytest.raises(ValidationError):
        DiscoverMoviesArgs(year_from=2000, year_to=1990)


def test_agent_reply_dedupes_and_bounds_confidence():
    r = AgentReply.model_validate(
        {
            "reply": "x",
            "recommendations": [
                {"title": "A", "tmdb_id": 1, "year": 2000, "reason": "r", "confidence": 0.5},
                {"title": "A", "tmdb_id": 1, "year": 2000, "reason": "r", "confidence": 0.5},
            ],
        }
    )
    assert len(r.recommendations) == 1
    with pytest.raises(ValidationError):
        AgentReply.model_validate(
            {"reply": "x", "recommendations": [{"title": "A", "tmdb_id": 1, "reason": "r", "confidence": 1.5}]}
        )


def test_parse_reply_handles_fences_and_reports_errors():
    assert parse_reply('```json\n{"reply": "hi"}\n```').reply == "hi"
    assert parse_reply('Sure! {"reply": "hi", "recommendations": []}').reply == "hi"
    with pytest.raises(ValueError, match="no JSON"):
        parse_reply("just text")
    with pytest.raises(ValueError, match="schema error"):
        parse_reply('{"recommendations": []}')


def test_parse_retry_after_formats():
    assert parse_retry_after("2") == 2.0
    assert parse_retry_after("Please try again in 1m3.2s. Need more tokens") == pytest.approx(63.2)
    assert parse_retry_after("350ms") == pytest.approx(0.35)
    assert parse_retry_after(None) is None


def test_tool_schemas_are_compact_and_strict():
    for tool in TOOLS.values():
        schema = tool.openai_schema()
        text = str(schema)
        assert "'null'" not in text and "'title': 'Movie Id'" not in text
        assert schema["function"]["description"]
        assert schema["function"]["parameters"]["additionalProperties"] is False
