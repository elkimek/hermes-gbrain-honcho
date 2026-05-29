#!/usr/bin/env python3
"""Production-readiness smoke/eval runner for a Hermes + Honcho + GBrain stack.

The runner is intentionally small and stdlib-only. It does two things:

1. validates the repo's eval case file so production claims are reviewable;
2. optionally checks local live endpoints without mutating memory or corpus state.

It is not a replacement for human review of answer quality. It is the repeatable
harness that tells an operator what still needs manual scoring.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import time
import urllib.error
import urllib.request
from dataclasses import dataclass
from pathlib import Path
from typing import Any


DEFAULT_CASES = Path(__file__).resolve().parents[1] / "evals" / "production-cases.json"


@dataclass
class CheckResult:
    name: str
    ok: bool
    detail: str


def load_cases(path: Path) -> dict[str, Any]:
    with path.open("r", encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, dict):
        raise ValueError("case file must contain a JSON object")
    cases = data.get("cases")
    if not isinstance(cases, list) or not cases:
        raise ValueError("case file must contain a non-empty 'cases' list")
    required = {"id", "layer", "prompt", "expected_evidence", "pass_criteria"}
    ids: set[str] = set()
    for i, case in enumerate(cases, start=1):
        if not isinstance(case, dict):
            raise ValueError(f"case {i} must be an object")
        missing = required - set(case)
        if missing:
            raise ValueError(f"case {i} missing fields: {', '.join(sorted(missing))}")
        if case["id"] in ids:
            raise ValueError(f"duplicate case id: {case['id']}")
        ids.add(case["id"])
        if case["layer"] not in {"honcho", "gbrain", "both", "neither"}:
            raise ValueError(f"case {case['id']} has invalid layer {case['layer']!r}")
        if not isinstance(case["pass_criteria"], list) or not case["pass_criteria"]:
            raise ValueError(f"case {case['id']} needs at least one pass criterion")
    return data


def http_get_json(url: str, timeout: float = 5.0) -> CheckResult:
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "hhg-production-evals"})
        with urllib.request.urlopen(req, timeout=timeout) as r:
            body = r.read(4096).decode("utf-8", errors="replace")
            try:
                parsed = json.loads(body)
            except json.JSONDecodeError:
                parsed = body[:200]
            return CheckResult(url, 200 <= r.status < 300, f"HTTP {r.status}: {parsed}")
    except Exception as exc:  # noqa: BLE001 - command-line diagnostic
        return CheckResult(url, False, f"{type(exc).__name__}: {exc}")


def gbrain_mcp_initialize(url: str, token: str | None, timeout: float = 10.0) -> CheckResult:
    payload = {
        "jsonrpc": "2.0",
        "id": 1,
        "method": "initialize",
        "params": {
            "protocolVersion": "2024-11-05",
            "capabilities": {},
            "clientInfo": {"name": "hhg-production-evals", "version": "0"},
        },
    }
    headers = {
        "Content-Type": "application/json",
        "Accept": "application/json, text/event-stream",
        "User-Agent": "hhg-production-evals",
    }
    if token:
        headers["Authorization"] = f"Bearer {token}"
    try:
        req = urllib.request.Request(url, data=json.dumps(payload).encode(), headers=headers, method="POST")
        with urllib.request.urlopen(req, timeout=timeout) as r:
            raw = r.read(8192).decode("utf-8", errors="replace")
            data_lines = [line[6:] for line in raw.splitlines() if line.startswith("data: ")]
            decoded = "\n".join(data_lines) if data_lines else raw
            parsed = json.loads(decoded)
            ok = "result" in parsed and parsed["result"].get("serverInfo", {}).get("name") == "gbrain"
            version = parsed.get("result", {}).get("serverInfo", {}).get("version", "unknown")
            return CheckResult("gbrain_mcp_initialize", ok, f"GBrain MCP initialized, version={version}")
    except urllib.error.HTTPError as exc:
        return CheckResult("gbrain_mcp_initialize", False, f"HTTP {exc.code}: {exc.reason}")
    except Exception as exc:  # noqa: BLE001
        return CheckResult("gbrain_mcp_initialize", False, f"{type(exc).__name__}: {exc}")


def run_live_checks() -> list[CheckResult]:
    hermes = os.getenv("HERMES_HEALTH_URL", "http://127.0.0.1:8642/health")
    honcho = os.getenv("HONCHO_HEALTH_URL", "http://127.0.0.1:8000/health")
    gbrain = os.getenv("GBRAIN_HEALTH_URL", "http://127.0.0.1:3131/health")
    mcp = os.getenv("GBRAIN_MCP_URL", "http://127.0.0.1:3131/mcp")
    token = os.getenv("MCP_GBRAIN_API_KEY") or os.getenv("GBRAIN_MCP_TOKEN")
    return [
        http_get_json(hermes),
        http_get_json(honcho),
        http_get_json(gbrain),
        gbrain_mcp_initialize(mcp, token),
    ]


def print_cases(data: dict[str, Any]) -> None:
    cases = data["cases"]
    by_layer: dict[str, int] = {}
    for case in cases:
        by_layer[case["layer"]] = by_layer.get(case["layer"], 0) + 1
    print(f"cases: {len(cases)}")
    print("by_layer:", ", ".join(f"{k}={by_layer[k]}" for k in sorted(by_layer)))
    print("\nmanual scoring required:")
    for case in cases:
        print(f"- {case['id']} [{case['layer']}]: {case['prompt']}")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Run production-readiness eval checks.")
    parser.add_argument("--cases", type=Path, default=DEFAULT_CASES)
    parser.add_argument("--check-only", action="store_true", help="Validate cases but do not touch live services.")
    parser.add_argument("--live", action="store_true", help="Run non-mutating live endpoint checks.")
    args = parser.parse_args(argv)

    started = time.strftime("%Y-%m-%dT%H:%M:%S%z")
    print(f"production-evals started_at={started}")
    data = load_cases(args.cases)
    print_cases(data)

    if args.check_only and not args.live:
        print("\nresult: PASS (case file validates; live checks skipped)")
        return 0

    if args.live:
        print("\nlive checks:")
        results = run_live_checks()
        for result in results:
            status = "PASS" if result.ok else "FAIL"
            print(f"- {status} {result.name}: {result.detail}")
        if not all(r.ok for r in results):
            print("\nresult: FAIL (one or more live checks failed)")
            return 1
        print("\nresult: PASS (non-mutating live checks passed; manual answer-quality scoring still required)")
        return 0

    print("\nresult: PASS (case file validates; pass --live for endpoint smoke checks)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
