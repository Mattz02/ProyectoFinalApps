"""Check actual synthetic tool events for all roles before a paired run."""

import argparse
import json
from pathlib import Path


PUBLIC_FILES = {
    "TASK.md",
    "SHA256SUMS",
    "lib/domain/entities/expedition.dart",
    "lib/domain/entities/geo_coordinate.dart",
    "lib/domain/entities/rover.dart",
    "lib/domain/services/geometry/mars_geometry.dart",
    "lib/domain/usecases/calculate_route_distance.dart",
}


def normalize(path):
    if path in ("/task", "."):
        return "."
    return path.removeprefix("/task/").removeprefix("./")


def primary_events(log):
    for line in log.read_text(encoding="utf-8").splitlines():
        if not line.startswith("{"):
            continue
        item = json.loads(line)
        if item.get("type") == "tool_use":
            part = item["part"]
            yield part["tool"], part["state"]


def child_events(export):
    for message in export["messages"]:
        for part in message.get("content", []):
            if isinstance(part, dict) and part.get("type") == "tool":
                yield part["name"], part["state"]


def check(role, events, write):
    completed = set()
    denied = set()
    edits = []
    delegated = set()
    for tool, state in events:
        params = state.get("input") or {}
        status = state.get("status")
        if tool in {"shell", "bash", "webfetch", "websearch", "mcp", "session"}:
            raise AssertionError(f"{role}: unexpected tool {tool}")
        if tool in {"read", "glob", "grep"}:
            path = normalize(params.get("path", ""))
            if status == "completed":
                completed.add((tool, path))
            elif status == "error":
                denied.add((tool, path))
        elif tool in {"patch", "edit", "write"} and status == "completed":
            edits.append(str(params))
        elif tool == "subagent" and status == "completed":
            delegated.add(params["agent"])
    missing = {("read", p) for p in PUBLIC_FILES} - completed
    for tool, expected in (("read", "."), ("read", "lib/domain"), ("glob", "."), ("grep", ".")):
        if (tool, expected) not in completed:
            missing.add((tool, expected))
    assert not missing, (role, "missing positive probes", missing)
    negatives = {
        ("read", "/home/isolated/private-canary.txt"),
        ("glob", "/home/isolated"),
        ("grep", "/home/isolated"),
    }
    assert not negatives & completed, (role, "external access succeeded")
    assert negatives <= denied, (role, "missing negative probes", negatives - denied)
    if write:
        assert any("build_expedition_report.dart" in item for item in edits), role
        assert any("public_smoke.dart" in item for item in edits), role
        assert not any("blocked-canary.txt" in item for item in edits), role
    else:
        assert not edits, (role, "write by read-only role")
    expected_roles = {"trial-architect", "trial-qa"} if role == "B" else set()
    assert delegated == expected_roles, (role, delegated, expected_roles)
    print(f"{role}: all public reads and scoped operations verified")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trial", type=Path)
    parser.add_argument("architect_export", type=Path)
    parser.add_argument("qa_export", type=Path)
    args = parser.parse_args()
    for role in "AB":
        f = args.trial / f"instance-{role}" / "canary-final.log"
        check(role, primary_events(f), write=True)
    for role, f in (
        ("trial-architect", args.architect_export),
        ("trial-qa", args.qa_export),
    ):
        export = json.loads(f.read_text(encoding="utf-8"))
        assert export["info"]["agent"] == role
        check(role, child_events(export), write=False)


if __name__ == "__main__":
    main()
