from sqlalchemy import select

from app.agent import FORCE_RESPOND, RESPOND_TOOL, Agent, salvage_failed_generation
from app.llm import LLMError, LLMResponse
from app.models import Message, Recommendation, ToolCallLog
from tests.conftest import TODAY, final, final_content, rec, tool_call


def make_agent(database, catalog, settings, llm):
    return Agent(database, llm, catalog, settings)


def test_tool_then_structured_answer_is_persisted(database, catalog, settings, scripted):
    llm = scripted(tool_call("recommend_similar", {"seed_movie_ids": [3], "k": 3}), final("Try these", [rec(7), rec(2)]))
    turn = make_agent(database, catalog, settings, llm).chat("u1", "something like Black Hole Voyage", today=TODAY)
    assert turn.structured_first_try and not turn.repaired and turn.error is None
    assert [o.name for o in turn.tool_outcomes] == ["recommend_similar"]
    assert [r.tmdb_id for r in turn.reply.recommendations] == [7, 2]
    assert turn.llm_calls == 2
    # the tool result was fed back to the model
    assert llm.requests[1]["messages"][-1]["role"] == "tool"
    with database.session() as s:
        assert s.scalar(select(ToolCallLog.name)) == "recommend_similar"
        assert len(s.scalars(select(Recommendation)).all()) == 2
        roles = [m.role for m in s.scalars(select(Message).order_by(Message.id))]
        assert roles == ["user", "assistant"]


def test_guardrails_drop_watched_avoided_and_ungrounded(database, catalog, settings, scripted):
    agent = make_agent(
        database,
        catalog,
        settings,
        scripted(
            tool_call("log_watched", {"movie_id": 7}, "a"),
            final("logged"),
            tool_call("save_preference", {"kind": "avoid", "value": "horror"}, "b"),
            final("noted"),
            tool_call("search_movies", {"query": "space"}, "c"),
            final("here", [rec(7), rec(10), rec(2), {**rec(2), "tmdb_id": 4242}]),
        ),
    )
    agent.chat("u1", "I watched Mars Garden", today=TODAY)
    agent.chat("u1", "I hate horror", today=TODAY)
    turn = agent.chat("u1", "recommend space films", today=TODAY)
    assert [r.tmdb_id for r in turn.reply.recommendations] == [2]
    reasons = {r["tmdb_id"]: r["reason"] for r in turn.guardrail_removed}
    assert reasons[7] == "already watched"
    assert reasons[10].startswith("matches avoid")
    assert "unknown tmdb_id" in reasons[4242]
    assert len(turn.raw_reply.recommendations) == 4


def test_repair_prompt_recovers_invalid_json(database, catalog, settings, scripted):
    llm = scripted(LLMResponse(content="Here are some films!"), final("fixed"))
    turn = make_agent(database, catalog, settings, llm).chat("u1", "hi", today=TODAY)
    assert turn.repaired and not turn.structured_first_try and turn.reply.reply == "fixed"
    assert "invalid" in llm.requests[1]["messages"][-1]["content"]
    assert [t["function"]["name"] for t in llm.requests[1]["tools"]] == ["respond"]
    assert llm.requests[1]["tool_choice"] == FORCE_RESPOND


def test_unrepairable_output_falls_back_to_text(database, catalog, settings, scripted):
    llm = scripted(LLMResponse(content="plain words"), LLMResponse(content="still words"))
    turn = make_agent(database, catalog, settings, llm).chat("u1", "hi", today=TODAY)
    assert turn.reply.reply == "still words" and turn.reply.recommendations == []
    assert turn.error.startswith("unstructured")


def test_tool_budget_forces_final_answer(database, catalog, settings, scripted):
    settings = settings.__class__(**{**settings.__dict__, "max_tool_calls_per_turn": 2})
    llm = scripted(
        tool_call("search_movies", {"query": "space"}, "1"),
        tool_call("search_movies", {"query": "mars"}, "2"),
        final("done"),
    )
    turn = make_agent(database, catalog, settings, llm).chat("u1", "find", today=TODAY)
    assert len(turn.tool_outcomes) == 2 and turn.reply.reply == "done"
    assert [t["function"]["name"] for t in llm.requests[2]["tools"]] == ["respond"]


def test_off_topic_never_returns_cards(database, catalog, settings, scripted):
    llm = scripted(final("I can only help with movies.", [rec(1)], off_topic=True))
    turn = make_agent(database, catalog, settings, llm).chat("u1", "write my essay", today=TODAY)
    assert turn.reply.off_topic and turn.reply.recommendations == []


def test_long_and_short_term_memory_reach_the_prompt(database, catalog, settings, scripted):
    llm = scripted(
        tool_call("log_watched", {"movie_id": 2, "date": "2026-11-22", "rating": 9}),
        final("Logged Star Signal"),
        final("You watched Star Signal"),
    )
    agent = make_agent(database, catalog, settings, llm)
    first = agent.chat("u1", "I watched Star Signal on Sunday, 9/10", today=TODAY)
    agent.chat("u1", "what did I just log?", conversation_id=first.conversation_id, today=TODAY)
    msgs = llm.requests[2]["messages"]
    assert "2026-11-22 | Star Signal (2016) [2] | 9/10" in msgs[0]["content"]  # long-term
    assert "Today is 2026-11-26 (Thursday)" in msgs[0]["content"]
    assert [m["role"] for m in msgs[1:]] == ["user", "assistant", "user"]  # short-term


def test_conversation_of_other_user_is_not_reused(database, catalog, settings, scripted):
    agent = make_agent(database, catalog, settings, scripted(final("a"), final("b")))
    first = agent.chat("u1", "hi", today=TODAY)
    second = agent.chat("u2", "hi", conversation_id=first.conversation_id, today=TODAY)
    assert second.conversation_id != first.conversation_id


def test_plain_json_content_is_accepted_as_fallback(database, catalog, settings, scripted):
    turn = make_agent(database, catalog, settings, scripted(final_content("plain"))).chat("u1", "hi", today=TODAY)
    assert turn.structured_first_try and turn.reply.reply == "plain"


def test_invalid_respond_arguments_are_repaired_via_tool_message(database, catalog, settings, scripted):
    bad = tool_call("respond", {"reply": "x", "recommendations": [{"title": "A", "tmdb_id": 1}]}, "r1")
    llm = scripted(bad, final("fixed"))
    turn = make_agent(database, catalog, settings, llm).chat("u1", "hi", today=TODAY)
    assert turn.repaired and turn.reply.reply == "fixed"
    last = llm.requests[1]["messages"][-1]
    assert last["role"] == "tool" and last["tool_call_id"] == "r1" and "schema error" in last["content"]


class RejectingProvider:
    """Simulates Groq's tool_use_failed when the model calls a non-existent 'json' tool."""

    model = "fake"

    def __init__(self, generation: str):
        self.generation = generation

    def chat(self, messages, tools, tool_choice="auto"):
        err = LLMError("LLM bad request: tool_use_failed")
        err.failed_generation = self.generation
        raise err


def test_rejected_generation_is_salvaged_when_valid(database, catalog, settings):
    gen = '{"name": "json", "arguments": {"reply": "salvaged", "recommendations": [], "off_topic": false}}'
    turn = make_agent(database, catalog, settings, RejectingProvider(gen)).chat("u1", "hi", today=TODAY)
    assert turn.salvaged and turn.reply.reply == "salvaged" and turn.error is None
    assert salvage_failed_generation("not json") is None


def test_rejected_generation_that_is_garbage_retries_then_fails_gracefully(database, catalog, settings):
    turn = make_agent(database, catalog, settings, RejectingProvider("<|garbage|>")).chat("u1", "hi", today=TODAY)
    assert turn.llm_calls == 2 and turn.error.startswith("LLM bad request")
    assert "Sorry" in turn.reply.reply


def test_respond_tool_schema_matches_agent_reply_model():
    from app.schemas import AgentReply, RecommendationItem

    params = RESPOND_TOOL["function"]["parameters"]
    assert set(params["properties"]) == set(AgentReply.model_fields)
    item = params["properties"]["recommendations"]["items"]["properties"]
    assert set(item) == set(RecommendationItem.model_fields)
