"""Capture UI screenshots with Playwright against a locally started server (real LLM + TMDB).

Usage (from agent/): python scripts/screenshots.py
Writes docs/screenshots/*.png. Uses a throwaway SQLite DB so real user data is untouched.
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

from playwright.sync_api import sync_playwright

AGENT = Path(__file__).resolve().parents[1]
OUT = AGENT / "docs" / "screenshots"
PORT = 8765
BASE = f"http://127.0.0.1:{PORT}"


def wait_for_server(timeout: float = 90) -> None:
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            urllib.request.urlopen(f"{BASE}/healthz", timeout=2)
            return
        except OSError:
            time.sleep(1)
    raise RuntimeError("server did not start")


def send(page, text: str) -> None:
    before = page.locator(".msg.bot:not(.typing)").count()
    page.fill("#input", text)
    page.click("#send")
    page.wait_for_function(
        "n => document.querySelectorAll('.msg.bot:not(.typing)').length > n && !document.querySelector('.typing')",
        arg=before,
        timeout=300_000,
    )
    page.wait_for_timeout(1500)  # let posters load


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    db = Path(tempfile.mkdtemp()) / "screens.db"
    env = {**os.environ, "DATABASE_URL": f"sqlite:///{db.as_posix()}", "LLM_RATE_LIMIT_MAX_WAIT_S": "70", "TURN_TIMEOUT_S": "300"}
    server = subprocess.Popen(
        [sys.executable, "-m", "uvicorn", "app.main:get_app", "--factory", "--port", str(PORT)],
        cwd=AGENT,
        env=env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    try:
        wait_for_server()
        admin_pw = os.environ.get("ADMIN_PASSWORD") or _read_agent_env("ADMIN_PASSWORD")
        with sync_playwright() as p:
            browser = p.chromium.launch()
            phone = browser.new_context(
                viewport={"width": 390, "height": 844}, device_scale_factor=2, is_mobile=True, color_scheme="dark"
            )
            page = phone.new_page()
            page.goto(BASE)
            page.wait_for_timeout(500)
            page.screenshot(path=OUT / "01-welcome.png")
            send(page, "I watched Arrival last week and loved it, 9/10. I don't like horror.")
            send(page, "Recommend something like what I watched last week")
            first_up = page.locator(".card .up").first
            if first_up.count():
                first_up.click()
            page.wait_for_timeout(500)
            page.screenshot(path=OUT / "02-recommendations.png")
            page.locator(".cards").last.screenshot(path=OUT / "03-cards.png")
            page.click("#menuBtn")
            page.wait_for_timeout(800)
            page.evaluate("window.scrollTo(0, 0)")
            page.screenshot(path=OUT / "04-privacy.png")
            if admin_pw:
                desk = browser.new_context(
                    viewport={"width": 900, "height": 1000},
                    color_scheme="dark",
                    http_credentials={"username": "admin", "password": admin_pw},
                )
                admin = desk.new_page()
                admin.goto(f"{BASE}/admin/stats")
                admin.screenshot(path=OUT / "05-admin.png", full_page=True)
            browser.close()
        print("screenshots written to", OUT)
        return 0
    finally:
        server.terminate()
        server.wait(timeout=15)


def _read_agent_env(key: str) -> str | None:
    env_file = AGENT / ".env"
    if env_file.exists():
        for line in env_file.read_text(encoding="utf-8").splitlines():
            if line.startswith(f"{key}="):
                return line.split("=", 1)[1].strip()
    return None


if __name__ == "__main__":
    raise SystemExit(main())
