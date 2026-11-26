"""Pydantic models: tool arguments, the agent's structured reply, and API payloads."""

from __future__ import annotations

from datetime import date as Date
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.dates import Period, RelativeDay

# --------------------------------------------------------------------------- tools


class _Args(BaseModel):
    # Reject unknown keys so a hallucinated argument surfaces as a tool error
    # the model can correct, instead of being silently ignored.
    model_config = ConfigDict(extra="forbid")


class SearchMoviesArgs(_Args):
    """Search TMDB by title/keywords. Use to resolve a title the user mentions to a movie_id."""

    query: str = Field(min_length=1, max_length=100)
    year: int | None = Field(default=None, ge=1888, le=2100, description="Release year filter")


class GetMovieDetailsArgs(_Args):
    """Full details (runtime, director, cast, genres, overview) for one movie."""

    movie_id: int = Field(gt=0)


SortBy = Literal["popularity", "rating", "release_date"]


class DiscoverMoviesArgs(_Args):
    """Browse TMDB by filters (genre, years, rating, language). Watched films are excluded."""

    genres: list[str] = Field(default_factory=list, max_length=5, description="Genre names, e.g. ['comedy']")
    exclude_genres: list[str] = Field(default_factory=list, max_length=5)
    year_from: int | None = Field(default=None, ge=1888, le=2100)
    year_to: int | None = Field(default=None, ge=1888, le=2100)
    min_rating: float | None = Field(default=None, ge=0, le=10)
    language: str | None = Field(default=None, min_length=2, max_length=2, description="ISO 639-1, e.g. 'ko'")
    sort_by: SortBy = "popularity"

    @model_validator(mode="after")
    def _years(self) -> DiscoverMoviesArgs:
        if self.year_from and self.year_to and self.year_from > self.year_to:
            raise ValueError("year_from must be <= year_to")
        return self


class GetWatchHistoryArgs(_Args):
    """The user's logged films, newest first. For relative periods pass `period` and the server computes
    the exact dates; use since/until only for explicit calendar dates."""

    period: Period | None = Field(default=None, description="e.g. 'last_week' (= the 7 days before today)")
    since: Date | None = Field(default=None, description="Inclusive start date YYYY-MM-DD")
    until: Date | None = Field(default=None, description="Inclusive end date YYYY-MM-DD")
    limit: int = Field(default=20, ge=1, le=100)

    @model_validator(mode="after")
    def _range(self) -> GetWatchHistoryArgs:
        if self.period and (self.since or self.until):
            raise ValueError("pass either period or since/until, not both")
        if self.since and self.until and self.since > self.until:
            raise ValueError("since must be <= until")
        return self


class LogWatchedArgs(_Args):
    """Record that the user watched a movie (only when they say they watched it). For relative dates
    pass `when` (e.g. 'yesterday', 'last_saturday') or `days_ago`; the server computes the date."""

    movie_id: int = Field(gt=0)
    rating: float | None = Field(default=None, ge=0, le=10, description="0-10 scale")
    when: RelativeDay | None = None
    days_ago: int | None = Field(default=None, ge=0, le=36500, description="e.g. 3 for 'three days ago'")
    date: Date | None = Field(default=None, description="Explicit YYYY-MM-DD only; default today")

    @model_validator(mode="after")
    def _one_date(self) -> LogWatchedArgs:
        if sum(x is not None for x in (self.when, self.days_ago, self.date)) > 1:
            raise ValueError("pass at most one of when, days_ago, date")
        return self


PreferenceKind = Literal["like", "avoid", "language", "min_year"]


class SavePreferenceArgs(_Args):
    """Persist a long-term taste preference. like/avoid take a genre, keyword or person;
    language takes an ISO 639-1 code; min_year takes a year."""

    kind: PreferenceKind
    value: str = Field(min_length=1, max_length=60)

    @model_validator(mode="after")
    def _normalise(self) -> SavePreferenceArgs:
        self.value = self.value.strip().lower()
        if self.kind == "min_year" and not (self.value.isdigit() and 1888 <= int(self.value) <= 2100):
            raise ValueError("min_year value must be a 4-digit year")
        if self.kind == "language" and not (len(self.value) == 2 and self.value.isalpha()):
            raise ValueError("language value must be an ISO 639-1 code like 'en'")
        return self


class RecommendSimilarArgs(_Args):
    """Embedding-similarity recommendations from seed movie ids, from the films the user watched in a
    period (seed_period, e.g. 'last_week' for "like what I watched last week"), and/or free text.
    Automatically excludes watched films and the user's 'avoid' preferences."""

    seed_movie_ids: list[int] = Field(default_factory=list, max_length=10)
    seed_period: Period | None = Field(default=None, description="Seed with films watched in this period")
    text: str | None = Field(default=None, max_length=300, description="e.g. 'slow-burn space mystery'")
    k: int = Field(default=5, ge=1, le=10)

    @model_validator(mode="after")
    def _needs_seed(self) -> RecommendSimilarArgs:
        if not self.seed_movie_ids and not self.seed_period and not (self.text and self.text.strip()):
            raise ValueError("provide seed_movie_ids, seed_period or text")
        return self


# --------------------------------------------------------------------------- structured output


class RecommendationItem(BaseModel):
    title: str = Field(min_length=1, max_length=300)
    tmdb_id: int = Field(gt=0)
    year: int | None = Field(default=None, ge=1888, le=2100)
    reason: str = Field(min_length=1, max_length=400)
    confidence: float = Field(ge=0, le=1)


class AgentReply(BaseModel):
    """The JSON object the model must return as its final message every turn."""

    reply: str = Field(min_length=1, max_length=2000)
    recommendations: list[RecommendationItem] = Field(default_factory=list, max_length=10)
    off_topic: bool = False

    @field_validator("recommendations")
    @classmethod
    def _unique_ids(cls, v: list[RecommendationItem]) -> list[RecommendationItem]:
        seen: set[int] = set()
        out = []
        for item in v:
            if item.tmdb_id not in seen:
                seen.add(item.tmdb_id)
                out.append(item)
        return out


# --------------------------------------------------------------------------- HTTP API


class ChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=1000)
    conversation_id: int | None = None
    client_date: Date | None = None


class RecommendationCard(RecommendationItem):
    rec_id: int
    poster_url: str | None = None
    genres: list[str] = Field(default_factory=list)


class ChatResponse(BaseModel):
    conversation_id: int
    reply: str
    recommendations: list[RecommendationCard]
    off_topic: bool
    tools_used: list[str]
    latency_ms: int


class FeedbackRequest(BaseModel):
    rec_id: int
    value: Literal[1, -1]
