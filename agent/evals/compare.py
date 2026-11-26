"""Build a before -> after markdown comparison from two results.jsonl files.

Usage (from agent/):
    python -m evals.compare evals/runs/1-baseline/results.jsonl evals/runs/2-server-dates/results.jsonl
"""

from __future__ import annotations

import json
import statistics
import sys
from collections import defaultdict
from pathlib import Path

from evals.run_evals import CATEGORY_ORDER


def load(path: Path) -> tuple[dict, list[dict]]:
    rows = [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]
    meta = next(r for r in rows if r.get("type") == "meta")
    return meta, [r for r in rows if r.get("type") != "meta"]


def summary(cases: list[dict]) -> dict:
    turns = [t for c in cases for t in c["turns"]]
    by_cat: dict[str, list[bool]] = defaultdict(list)
    for c in cases:
        by_cat[c["category"]].append(c["passed"])
    checks = [x for t in turns for x in t["checks"]]
    return {
        "n": len(cases),
        "passed": sum(c["passed"] for c in cases),
        "cats": {k: (sum(v), len(v)) for k, v in by_cat.items()},
        "checks": (sum(x["ok"] for x in checks), len(checks)),
        "lat_net": statistics.fmean(t["latency_ms"] - t["rate_limit_wait_ms"] for t in turns) / 1000 if turns else 0,
        "tools": statistics.fmean(len(t["tools"]) for t in turns) if turns else 0,
        "llm": statistics.fmean(t["llm_calls"] for t in turns) if turns else 0,
        "prompt_tokens": statistics.fmean(t["prompt_tokens"] for t in turns) if turns else 0,
        "first_try": (sum(t["structured_first_try"] and not t["salvaged"] for t in turns), len(turns)),
        "outcomes": {c["id"]: c["passed"] for c in cases},
    }


def _rate(p: int, n: int) -> str:
    return f"{p}/{n} ({100 * p / n:.1f}%)" if n else "n/a"


def compare(before_path: Path, after_path: Path) -> str:
    mb, cb = load(before_path)
    ma, ca = load(after_path)
    b, a = summary(cb), summary(ca)
    lines = [
        "| | Before | After |",
        "|---|---|---|",
        f"| Model | `{mb['model']}` (reasoning_effort={mb['reasoning_effort']}) | `{ma['model']}` (reasoning_effort={ma['reasoning_effort']}) |",
        f"| Conversations run | {b['n']} of {mb['total_cases']} | {a['n']} of {ma['total_cases']} |",
        f"| **Overall pass rate** | **{_rate(b['passed'], b['n'])}** | **{_rate(a['passed'], a['n'])}** |",
    ]
    for cat in CATEGORY_ORDER:
        pb, nb = b["cats"].get(cat, (0, 0))
        pa, na = a["cats"].get(cat, (0, 0))
        bold = "**" if cat == "date_reasoning" else ""
        lines.append(f"| {bold}{cat}{bold} | {bold}{_rate(pb, nb)}{bold} | {bold}{_rate(pa, na)}{bold} |")
    lines += [
        f"| Individual checks passed | {_rate(*b['checks'])} | {_rate(*a['checks'])} |",
        f"| Structured output valid on first attempt | {_rate(*b['first_try'])} | {_rate(*a['first_try'])} |",
        f"| Avg latency per turn (excl. rate-limit waits) | {b['lat_net']:.2f} s | {a['lat_net']:.2f} s |",
        f"| Avg tool calls per turn | {b['tools']:.2f} | {a['tools']:.2f} |",
        f"| Avg LLM calls per turn | {b['llm']:.2f} | {a['llm']:.2f} |",
        f"| Avg prompt tokens per turn | {b['prompt_tokens']:.0f} | {a['prompt_tokens']:.0f} |",
    ]
    flips = [
        (cid, b["outcomes"][cid], a["outcomes"][cid])
        for cid in b["outcomes"]
        if cid in a["outcomes"] and b["outcomes"][cid] != a["outcomes"][cid]
    ]
    lines += ["", "Conversations whose result changed:", ""]
    lines += [f"- `{cid}`: {'pass' if x else 'fail'} → {'pass' if y else 'fail'}" for cid, x, y in flips] or ["- none"]
    return "\n".join(lines)


if __name__ == "__main__":
    print(compare(Path(sys.argv[1]), Path(sys.argv[2])))
