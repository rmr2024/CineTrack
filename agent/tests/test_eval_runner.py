from datetime import date

from evals.run_evals import render_user_text, resolve_date


def test_resolve_relative_dates():
    thu = date(2026, 11, 26)  # a Thursday
    assert resolve_date("-0d", thu) == thu
    assert resolve_date("-3d", thu) == date(2026, 11, 23)
    assert resolve_date("last_saturday", thu) == date(2026, 11, 21)
    assert resolve_date("last_saturday", date(2026, 11, 28)) == date(2026, 11, 21)  # on a Saturday -> previous one
    assert resolve_date("last_month:5", thu) == date(2026, 10, 5)
    assert resolve_date("months_ago:2:14", date(2026, 1, 10)) == date(2025, 11, 14)
    assert resolve_date(7, thu) == date(2026, 11, 19)


def test_render_month_name():
    assert render_user_text("in {last_month_name}?", date(2026, 1, 3)) == "in December?"


def test_contains_normalises_hyphens_and_quotes():
    from evals.run_evals import _contains

    assert _contains("You enjoy science‑fiction films.", "science fiction")
    assert _contains("Sci-fi it is", "sci fi")
    assert _contains("I’m sorry", "i'm sorry")
    assert not _contains("You enjoy dramas.", "science fiction")
