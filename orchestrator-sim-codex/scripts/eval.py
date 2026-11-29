#!/usr/bin/env python3
import json
from datetime import datetime
import os
from pathlib import Path
import re
import sqlite3
import sys

from engine import ROOT, REMOTE, STATE, gh_json, invoke, read, result, save


def product_tests(suites):
    for suite in suites:
        for spec in suite.get("specs", []):
            if Path(spec["file"]).name != "smoke.spec.ts":
                yield from spec.get("tests", [])
        yield from product_tests(suite.get("suites", []))


def journeys():
    output = STATE / "eval-checks"
    output.mkdir(parents=True, exist_ok=True)
    with (output / "command.log").open("w") as log:
        completed = invoke("bash", str(ROOT / "scripts/checks.sh"), str(output),
                           cwd=ROOT, limit=1000, log=log, check=False)
    checks = read(output / "checks.json") if (output / "checks.json").exists() else {}
    report = output / "playwright.json"
    data = read(report) if report.exists() else {}
    stats = data.get("stats", {})
    tests = list(product_tests(data.get("suites", [])))
    products = {"total": len(tests), "passed": sum(
        test.get("status") == "expected" and test.get("expectedStatus") == "passed" for test in tests)}
    save(STATE / "eval-journeys.json", {"exit": completed.returncode, "stats": stats, "checks": checks,
                                      "product_journeys": products})
    result("complete", checks_ok=checks.get("ok"), stats=stats, product_journeys=products)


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


def lighthouse():
    path = STATE / "lighthouse.json"
    with (STATE / "lighthouse.log").open("w") as log:
        command = invoke("bash", str(ROOT / "scripts/lighthouse.sh"), str(path),
                         cwd=ROOT, limit=125, log=log, check=False)
    result("complete" if command.returncode == 0 and path.exists() else "unavailable",
           exit=command.returncode)


def feature_metrics(feature, workflows):
    run_records = [run for run in workflows if run["id"] in feature["runs"]]
    if len(run_records) != len(feature["runs"]):
        raise ValueError("feature run registry differs from Archon history")
    feature_state = STATE / feature["id"].lower()
    transcripts = Path(os.environ["ARCHON_HOME"]) / "workspaces"
    events = []
    for run in run_records:
        transcript, = transcripts.glob(f"*/*/logs/{run['id']}.jsonl")
        events.extend(json.loads(line) for line in transcript.read_text().splitlines())
    steps = [event for event in events if event["type"] == "node_start"]
    wall = 0
    if run_records and all(run["completed_at"] for run in run_records):
        start = datetime.fromisoformat(run_records[0]["started_at"])
        finish = max(datetime.fromisoformat(run["completed_at"]) for run in run_records)
        wall = round((finish - start).total_seconds() / 60, 3)
    attempts = sorted(feature_state.glob("attempts/*/verdict.json"))
    last_report = attempts[-1].with_name("playwright.json") if attempts else None
    last_stats = read(last_report)["stats"] if last_report and last_report.exists() else {}
    rounds = feature_state / "fixes.json"
    return {
        **feature,
        "archon_runs": len(run_records),
        "steps_run": len(steps),
        "fix_rounds": len(read(rounds)) if rounds.exists() else 0,
        "review_rounds": sum(event.get("step") == "review" for event in steps),
        "failed_local_check_runs": sum(read(path)["status"] in {"red", "blocked"} for path in attempts),
        "failed_ci_runs": feature.get("failed_ci_runs", 0),
        "active_min": round(sum(event.get("duration_ms") or 0 for event in events
                                if event["type"] in {"node_complete", "node_error"}
                                and event.get("execution", {}).get("node", {}).get("kind") != "wait") / 60000, 3),
        "wall_min": wall,
        "cost_usd": None,
        "first_run_clean": bool(feature["pr"] and len(run_records) == 1
                                and run_records[0]["status"] == "completed" and not rounds.exists()),
        "tests_passed": last_stats.get("expected"),
    }


def scorecard():
    evidence = ROOT / "eval"
    evidence.mkdir(exist_ok=True)
    check_data = read(STATE / "eval-journeys.json")
    workflows = history()
    features = [feature_metrics(feature, workflows) for feature in read(STATE / "features.json")]
    stats = check_data["stats"]
    lighthouse_path = STATE / "lighthouse.json"
    lighthouse_scores = [read(lighthouse_path)] if lighthouse_path.exists() else []
    decisions = ROOT / "decisions" / "SIMULATED.md"
    recorded = decisions.read_text() if decisions.exists() else ""
    metrics = {
        "agent": "codex",
        "preflight": {"result": "GO", "mode": "B", "verifier_method": None, "runs_from_folder": "yes"},
        "features": features,
        "eval": {
            "journeys_passed": check_data["product_journeys"]["passed"],
            "journeys_total": check_data["product_journeys"]["total"],
            "lighthouse": lighthouse_scores,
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
        f"Integrated product journeys: {metrics['eval']['journeys_passed']} of "
        f"{metrics['eval']['journeys_total']}. The baseline smoke test is excluded from this count.",
        "",
        "| Feature | Issue | PR | Merged | Workflow runs | Local failures | CI failures | Result |",
        "|---|---|---|---|---|---|---|---|",
    ]
    for feature in features:
        lines.append("| " + " | ".join(str(feature.get(key) if feature.get(key) is not None else "N/A")
                     for key in ("id", "issue", "pr", "merged", "archon_runs", "failed_local_check_runs",
                                 "failed_ci_runs", "disposition")) + " |")
    lines += ["", f"Lighthouse at the integrated homepage: {lighthouse_scores or 'N/A'}.",
              "Archon active minutes exclude wait nodes. End-to-end feature wall minutes include gaps.",
              "Unavailable measurements are N/A in the scorecard and null in METRICS.json."]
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
    {"journeys": journeys, "lighthouse": lighthouse, "scorecard": scorecard, "publish": publish}[sys.argv[1]]()
