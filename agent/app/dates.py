"""Server-side date resolution. The model names a period ("last_week"); the server computes exact dates.

LLMs are unreliable at calendar arithmetic (e.g. resolving "last Saturday"), so tools accept these
symbolic values and this module is the single source of truth for what they mean.
"""

from __future__ import annotations

from datetime import date, timedelta
from typing import Literal, get_args

Period = Literal["today", "yesterday", "this_week", "last_week", "this_month", "last_month", "this_year"]
RelativeDay = Literal[
    "today",
    "yesterday",
    "last_monday",
    "last_tuesday",
    "last_wednesday",
    "last_thursday",
    "last_friday",
    "last_saturday",
    "last_sunday",
]
_WEEKDAYS = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]


def period_range(period: Period, today: date) -> tuple[date, date]:
    """Inclusive (since, until) for a named period, relative to ``today``.

    'last_week' is the 7 days before today (today-7 .. today-1), matching how people use
    "what I watched last week" in conversation rather than the previous calendar week.
    """
    if period == "today":
        return today, today
    if period == "yesterday":
        y = today - timedelta(days=1)
        return y, y
    if period == "this_week":
        return today - timedelta(days=today.weekday()), today
    if period == "last_week":
        return today - timedelta(days=7), today - timedelta(days=1)
    if period == "this_month":
        return today.replace(day=1), today
    if period == "last_month":
        end = today.replace(day=1) - timedelta(days=1)
        return end.replace(day=1), end
    if period == "this_year":
        return today.replace(month=1, day=1), today
    raise ValueError(f"unknown period {period!r}")


def relative_day(when: RelativeDay, today: date) -> date:
    """'last_saturday' = the most recent Saturday strictly before today."""
    if when == "today":
        return today
    if when == "yesterday":
        return today - timedelta(days=1)
    target = _WEEKDAYS.index(when.removeprefix("last_"))
    back = (today.weekday() - target) % 7 or 7
    return today - timedelta(days=back)


def describe(today: date) -> str:
    """Compact line for the system prompt so the model can talk about dates naturally."""
    spans = ", ".join(f"{p}={s.isoformat()}..{u.isoformat()}" for p in get_args(Period) for s, u in [period_range(p, today)])
    return f"Today is {today.isoformat()} ({today.strftime('%A')}). Periods: {spans}."
