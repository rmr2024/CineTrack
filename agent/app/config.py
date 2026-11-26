"""Runtime configuration.

Secrets are read from environment variables. For local development we load the
repo-root ``.env`` (shared with the Flutter app) and then ``agent/.env`` (agent-only
overrides such as ADMIN_PASSWORD). Values are never logged.
"""

from __future__ import annotations

import os
from dataclasses import dataclass, field
from functools import lru_cache
from pathlib import Path

from dotenv import load_dotenv

AGENT_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = AGENT_DIR.parent


def _load_env_files() -> None:
    # override=False: real environment variables (Docker/Render) always win.
    for candidate in (REPO_ROOT / ".env", AGENT_DIR / ".env"):
        if candidate.is_file():
            load_dotenv(candidate, override=False)


def _int(name: str, default: int) -> int:
    raw = os.getenv(name)
    return int(raw) if raw not in (None, "") else default


def _float(name: str, default: float) -> float:
    raw = os.getenv(name)
    return float(raw) if raw not in (None, "") else default


@dataclass(frozen=True)
class Settings:
    tmdb_api_key: str = ""
    tmdb_base_url: str = "https://api.themoviedb.org/3"
    tmdb_image_base_url: str = "https://image.tmdb.org/t/p"
    llm_base_url: str = "https://api.groq.com/openai/v1"
    llm_api_key: str = field(default="", repr=False)
    llm_model: str = "openai/gpt-oss-120b"
    llm_reasoning_effort: str = "medium"
    database_url: str = f"sqlite:///{(AGENT_DIR / 'cinetrack_agent.db').as_posix()}"
    embedding_model: str = "sentence-transformers/all-MiniLM-L6-v2"
    admin_password: str = field(default="", repr=False)
    max_tool_calls_per_turn: int = 6
    max_llm_calls_per_turn: int = 8
    short_term_messages: int = 10
    rate_limit_per_minute: int = 10
    daily_llm_call_cap: int = 500
    llm_timeout_s: float = 45.0
    tmdb_timeout_s: float = 10.0
    turn_timeout_s: float = 90.0
    llm_rate_limit_max_wait_s: float = 20.0
    cookie_secure: bool = False

    @classmethod
    def from_env(cls) -> Settings:
        _load_env_files()
        return cls(
            tmdb_api_key=os.getenv("TMDB_API_KEY", ""),
            tmdb_base_url=os.getenv("TMDB_BASE_URL", cls.tmdb_base_url),
            tmdb_image_base_url=os.getenv("TMDB_IMAGE_BASE_URL", cls.tmdb_image_base_url),
            llm_base_url=os.getenv("OPENAI_BASE_URL", cls.llm_base_url),
            llm_api_key=os.getenv("OPENAI_API_KEY", ""),
            llm_model=os.getenv("LLM_MODEL", cls.llm_model),
            llm_reasoning_effort=os.getenv("LLM_REASONING_EFFORT", cls.llm_reasoning_effort),
            database_url=os.getenv("DATABASE_URL", cls.database_url),
            embedding_model=os.getenv("EMBEDDING_MODEL", cls.embedding_model),
            admin_password=os.getenv("ADMIN_PASSWORD", ""),
            max_tool_calls_per_turn=_int("MAX_TOOL_CALLS_PER_TURN", cls.max_tool_calls_per_turn),
            max_llm_calls_per_turn=_int("MAX_LLM_CALLS_PER_TURN", cls.max_llm_calls_per_turn),
            short_term_messages=_int("SHORT_TERM_MESSAGES", cls.short_term_messages),
            rate_limit_per_minute=_int("RATE_LIMIT_PER_MINUTE", cls.rate_limit_per_minute),
            daily_llm_call_cap=_int("DAILY_LLM_CALL_CAP", cls.daily_llm_call_cap),
            llm_timeout_s=_float("LLM_TIMEOUT_S", cls.llm_timeout_s),
            tmdb_timeout_s=_float("TMDB_TIMEOUT_S", cls.tmdb_timeout_s),
            turn_timeout_s=_float("TURN_TIMEOUT_S", cls.turn_timeout_s),
            llm_rate_limit_max_wait_s=_float("LLM_RATE_LIMIT_MAX_WAIT_S", cls.llm_rate_limit_max_wait_s),
            cookie_secure=os.getenv("COOKIE_SECURE", "false").lower() == "true",
        )


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings.from_env()
