from datetime import date

import pytest

from app.dates import period_range, relative_day

THU = date(2026, 11, 26)


@pytest.mark.parametrize(
    "period,expected",
    [
        ("today", ("2026-11-26", "2026-11-26")),
        ("yesterday", ("2026-11-25", "2026-11-25")),
        ("this_week", ("2026-11-23", "2026-11-26")),
        ("last_week", ("2026-11-19", "2026-11-25")),
        ("this_month", ("2026-11-01", "2026-11-26")),
        ("last_month", ("2026-10-01", "2026-10-31")),
        ("this_year", ("2026-01-01", "2026-11-26")),
    ],
)
def test_period_range(period, expected):
    s, u = period_range(period, THU)
    assert (s.isoformat(), u.isoformat()) == expected


def test_last_month_across_year_boundary():
    assert period_range("last_month", date(2026, 1, 15)) == (date(2025, 12, 1), date(2025, 12, 31))


def test_relative_weekdays_are_strictly_before_today():
    assert relative_day("last_saturday", THU) == date(2026, 11, 21)
    assert relative_day("last_thursday", THU) == date(2026, 11, 19)  # same weekday -> a week ago
    assert relative_day("last_wednesday", THU) == date(2026, 11, 25)
