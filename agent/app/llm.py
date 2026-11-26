"""Provider-agnostic LLM interface with an OpenAI-compatible implementation (Groq)."""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from typing import Protocol


@dataclass
class ToolCall:
    id: str
    name: str
    arguments: str  # raw JSON string, validated by the tool layer


@dataclass
class LLMResponse:
    content: str | None
    tool_calls: list[ToolCall] = field(default_factory=list)
    prompt_tokens: int = 0
    completion_tokens: int = 0


class LLMError(RuntimeError):
    failed_generation: str = ""  # provider's rejected output, when available (debugging aid)


class LLMRateLimited(LLMError):
    def __init__(self, message: str, retry_after_s: float | None, daily: bool):
        super().__init__(message)
        self.retry_after_s = retry_after_s
        self.daily = daily  # True when a per-day quota (not per-minute) is exhausted


class LLMProvider(Protocol):
    model: str

    def chat(self, messages: list[dict], tools: list[dict] | None, tool_choice: str | dict = "auto") -> LLMResponse: ...


_DURATION = re.compile(r"(?:(\d+)h)?(?:(\d+)m(?!s))?(?:([\d.]+)s)?(?:([\d.]+)ms)?")


def parse_retry_after(text: str | None) -> float | None:
    """Parse '1.5', '2m3.2s', '350ms' or Groq's 'Please try again in 7m12.5s' into seconds."""
    if not text:
        return None
    try:
        return float(text)
    except ValueError:
        pass
    found = re.search(r"try again in\s+([\dhms.]+)", text)
    dm = _DURATION.fullmatch(found.group(1).rstrip(".") if found else text.strip())
    if not dm or not any(dm.groups()):
        return None
    h, mi, s, ms = dm.groups()
    return int(h or 0) * 3600 + int(mi or 0) * 60 + float(s or 0) + float(ms or 0) / 1000


class OpenAICompatibleProvider:
    def __init__(self, base_url: str, api_key: str, model: str, timeout_s: float, reasoning_effort: str | None):
        from openai import OpenAI

        if not api_key:
            raise LLMError("OPENAI_API_KEY is not configured")
        # max_retries=0: rate-limit policy is owned by the caller (agent / eval runner).
        self._client = OpenAI(base_url=base_url, api_key=api_key, timeout=timeout_s, max_retries=0)
        self.model = model
        # reasoning_effort is only understood by reasoning models (gpt-oss); others reject it.
        self._reasoning_effort = (reasoning_effort or None) if "gpt-oss" in model else None

    def chat(self, messages: list[dict], tools: list[dict] | None, tool_choice: str | dict = "auto") -> LLMResponse:
        import openai

        kwargs: dict = {"model": self.model, "messages": messages, "temperature": 0.2}
        if tools:
            kwargs["tools"] = tools
            kwargs["tool_choice"] = tool_choice
        if self._reasoning_effort:
            kwargs["extra_body"] = {"reasoning_effort": self._reasoning_effort}
        try:
            resp = self._client.chat.completions.create(**kwargs)
        except openai.RateLimitError as exc:
            body = str(exc)
            retry = parse_retry_after(exc.response.headers.get("retry-after")) or parse_retry_after(body)
            raise LLMRateLimited("LLM rate limited", retry, daily="per day" in body.lower()) from exc
        except openai.APITimeoutError as exc:
            raise LLMError("LLM request timed out") from exc
        except openai.BadRequestError as exc:
            # Groq returns 400 'tool_use_failed' when the model emits a malformed tool call.
            err = LLMError(f"LLM bad request: {getattr(exc, 'code', None) or 'invalid request'}")
            body = exc.body if isinstance(exc.body, dict) else {}
            err.failed_generation = str((body.get("error") or body).get("failed_generation") or "")[:2000]
            raise err from exc
        except openai.APIError as exc:
            raise LLMError(f"LLM API error: {type(exc).__name__}") from exc
        msg = resp.choices[0].message
        calls = [ToolCall(tc.id, tc.function.name, tc.function.arguments or "{}") for tc in (msg.tool_calls or [])]
        usage = resp.usage
        return LLMResponse(
            content=msg.content,
            tool_calls=calls,
            prompt_tokens=getattr(usage, "prompt_tokens", 0) or 0,
            completion_tokens=getattr(usage, "completion_tokens", 0) or 0,
        )


class ScriptedProvider:
    """Test double: replays a fixed list of responses and records every request."""

    model = "scripted"

    def __init__(self, responses: list[LLMResponse]):
        self._responses = list(responses)
        self.requests: list[dict] = []

    def chat(self, messages: list[dict], tools: list[dict] | None, tool_choice: str | dict = "auto") -> LLMResponse:
        self.requests.append({"messages": [dict(m) for m in messages], "tools": tools, "tool_choice": tool_choice})
        if not self._responses:
            raise AssertionError("ScriptedProvider ran out of responses")
        return self._responses.pop(0)
