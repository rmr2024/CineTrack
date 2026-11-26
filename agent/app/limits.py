"""Per-user request rate limiting and the global daily LLM-call cap."""

from __future__ import annotations

import threading
import time
from collections import defaultdict, deque
from datetime import UTC, datetime

from sqlalchemy import update

from app.db import Database
from app.models import LlmUsage


class RateLimited(Exception):
    def __init__(self, retry_after_s: int):
        super().__init__("rate limited")
        self.retry_after_s = retry_after_s


class DailyCapExceeded(Exception):
    pass


class SlidingWindowLimiter:
    """In-memory sliding window per key. Single-process only; swap for Redis when scaling out."""

    def __init__(self, max_requests: int, window_s: float = 60.0):
        self.max = max_requests
        self.window = window_s
        self._hits: dict[str, deque[float]] = defaultdict(deque)
        self._lock = threading.Lock()

    def check(self, key: str) -> None:
        now = time.monotonic()
        with self._lock:
            q = self._hits[key]
            while q and now - q[0] > self.window:
                q.popleft()
            if len(q) >= self.max:
                raise RateLimited(int(self.window - (now - q[0])) + 1)
            q.append(now)


class DailyLlmCap:
    def __init__(self, db: Database, cap: int):
        self.db = db
        self.cap = cap

    def reserve(self) -> int:
        """Atomically count one LLM call for today (UTC); raise if over the cap."""
        today = datetime.now(UTC).date()
        with self.db.session() as s:
            if s.get(LlmUsage, today) is None:
                s.add(LlmUsage(day=today, calls=0))
                s.flush()
            res = s.execute(
                update(LlmUsage).where(LlmUsage.day == today, LlmUsage.calls < self.cap).values(calls=LlmUsage.calls + 1)
            )
            if res.rowcount == 0:
                raise DailyCapExceeded()
            return s.get(LlmUsage, today).calls
