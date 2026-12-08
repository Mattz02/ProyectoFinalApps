"""Summarize observable trial logs without accessing provider state or holdout."""

import argparse
import collections
import json
from pathlib import Path


def measure(instance):
    token_counts = collections.Counter()
    tool_counts = collections.Counter()
    denied = []
    delegates = []
    reported_cost = []
    session_ids = set()
    for line in (instance / "trial.jsonl").read_text(encoding="utf-8").splitlines():
        try:
            event = json.loads(line)
        except ValueError:
            continue
        if "sessionID" in event:
            session_ids.add(event["sessionID"])
        part = event.get("part", {})
        if event.get("type") == "step_finish":
            if isinstance(part.get("cost"), (int, float)):
                reported_cost.append(part["cost"])
            tokens = part.get("tokens") or {}
            for key in ("input", "output", "reasoning"):
                if isinstance(tokens.get(key), int):
                    token_counts[key] += tokens[key]
            for key in ("read", "write"):
                cache = tokens.get("cache") or {}
                if isinstance(cache.get(key), int):
                    token_counts["cache_" + key] += cache[key]
        if event.get("type") == "tool_use":
            tool = part.get("tool")
            state = part.get("state", {})
            tool_counts[tool] += 1
            if "Permission denied" in (state.get("error") or ""):
                denied.append(tool)
            if tool == "subagent" and state.get("status") == "completed":
                delegates.append(state.get("input", {}).get("agent"))
    return {
        "startedUtc": (instance / "started.utc").read_text().strip(),
        "finishedUtc": (instance / "finished.utc").read_text().strip(),
        "elapsedSeconds": int((instance / "elapsed.s").read_text()),
        "launcherExit": int((instance / "exit-status").read_text()),
        "observedSessionCount": len(session_ids),
        "toolCalls": dict(tool_counts),
        "permissionDenials": denied,
        "delegatedRoles": sorted(set(delegates)),
        "reportedTokens": dict(token_counts) or None,
        "reportedCost": sum(reported_cost) if reported_cost else None,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trial", type=Path)
    args = parser.parse_args()
    summary = {arm: measure(args.trial / f"instance-{arm}") for arm in "AB"}
    print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
