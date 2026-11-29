#!/usr/bin/env python3
import json
import os
from pathlib import Path
import re
import sqlite3
import sys

from engine import ROOT, REMOTE, STATE, gh_json, invoke, read, result, save


def journeys():
    output = STATE / "eval-checks"
    output.mkdir(parents=True, exist_ok=True)
    with (output / "command.log").open("w") as log:
        completed = invoke("bash", str(ROOT / "scripts/checks.sh"), str(output),
                           cwd=ROOT, limit=1000, log=log, check=False)
    checks = read(output / "checks.json") if (output / "checks.json").exists() else {}
    report = output / "playwright.json"
    stats = read(report).get("stats", {}) if report.exists() else {}
    save(STATE / "eval-journeys.json", {"exit": completed.returncode, "stats": stats, "checks": checks})
    result("complete", checks_ok=checks.get("ok"), stats=stats)


def history():
    archon_home = Path(os.environ["ARCHON_HOME"])
    with sqlite3.connect(f"file:{archon_home / 'archon.db'}?mode=ro", uri=True) as db:
        db.row_factory = sqlite3.Row
        return [dict(row) for row in db.execute("""
            SELECT id, workflow_name, status, started_at, completed_at,
                   ROUND((JULIANDAY(completed_at)-JULIANDAY(started_at))*1440, 3) AS wall_min
            FROM remote_agent_workflow_runs
            ORDER BY started_at
        """)]


def scorecard():
    evidence = ROOT / "eval"
    evidence.mkdir(exist_ok=True)
    check_data = read(STATE / "eval-journeys.json")
    features = read(STATE / "features.json")
    stats = check_data["stats"]
    workflows = history()
    decisions = ROOT / "decisions" / "SIMULATED.md"
    recorded = decisions.read_text() if decisions.exists() else ""
    metrics = {
        "agent": "codex",
        "preflight": {"result": "GO", "mode": "B", "verifier_method": None, "runs_from_folder": "yes"},
        "features": features,
        "eval": {
            "journeys_passed": 0,
            "journeys_total": sum(feature["journeys_total"] for feature in features),
            "lighthouse": [],
        },
        "run": {
            "usage_limit_minutes_lost": None,
            "secrets_in_logs": None,
            "decisions_high": len(re.findall(r"^\| High \|", recorded, re.M)),
            "decisions_medium": len(re.findall(r"^\| Medium \|", recorded, re.M)),
            "decisions_low": len(re.findall(r"^\| Low \|", recorded, re.M)),
            "harness_bugs_found": None,
        },
        "verification": dict.fromkeys(("verified", "overstated", "contradicted", "unverified", "omissions")),
    }
    save(evidence / "METRICS.json", metrics)
    save(evidence / "archon-runs.json", workflows)
    save(evidence / "integrated-checks.json", check_data)
    lines = [
        "# Codex simulation scorecard", "",
        "Mode B. Archon ran the workflows, gates and checks. Codex handled the Mode B work.",
        "",
        f"Integrated browser check attempts with expected result: {stats.get('expected', 'N/A')}.",
        f"Integrated failed and flaky attempts: {stats.get('unexpected', 'N/A')} and {stats.get('flaky', 'N/A')}.",
        "The smoke checks cover the baseline. Product-journey coverage is measured separately.",
        "",
        "| Feature | Issue | PR | Merged | Workflow runs | Local failures | CI failures | Result |",
        "|---|---|---|---|---|---|---|---|",
    ]
    for feature in features:
        lines.append("| " + " | ".join(str(feature.get(key) if feature.get(key) is not None else "N/A")
                     for key in ("id", "issue", "pr", "merged", "archon_runs", "failed_local_check_runs",
                                 "failed_ci_runs", "disposition")) + " |")
    lines += ["", "Unavailable measurements are N/A in the scorecard and null in METRICS.json."]
    (evidence / "SCORECARD.md").write_text("\n".join(lines) + "\n")
    result("written", workflows=len(workflows))


def publish():
    title = "Codex simulation scorecard"
    known = gh_json("issue", "list", "-R", REMOTE, "--state", "all", "--search",
                    f"{title} in:title", "--json", "number,url,title")
    existing = [issue for issue in known if issue["title"] == title]
    if len(existing) > 1:
        raise ValueError("scorecard issue is ambiguous")
    if not existing:
        url = invoke("gh", "issue", "create", "-R", REMOTE, "--title", title,
                     "--body-file", str(ROOT / "eval/SCORECARD.md"), "--label", "sim:codex").stdout.strip()
    else:
        url = existing[0]["url"]
    if not re.fullmatch(r"https://github.com/yogex/lab/issues/\d+", url):
        raise ValueError("scorecard issue was not verified")
    save(STATE / "scorecard-issue.json", {"url": url})
    result("published", issue_url=url)


if __name__ == "__main__":
    {"journeys": journeys, "scorecard": scorecard, "publish": publish}[sys.argv[1]]()
