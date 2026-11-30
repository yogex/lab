#!/usr/bin/env python3
"""Per-feature metrics from Archon's run history (read-only).

Usage: metrics.py [--db PATH] [--since ISO] [--prefix claudex-] > history.json
Runs are grouped by the brief's first line, "FEATURE <id> ISSUE #<n> TIER <tier>".
Every number comes from Archon's own records; missing values are null, never estimated.
"""
import argparse, json, os, re, sqlite3
from collections import defaultdict
from datetime import datetime, timezone

WAIT = {"clarify-answer", "spec-approval", "gap-gate", "pr-gate", "merge-gate", "ci-gate"}

def ts(s):
    return datetime.fromisoformat(s.replace("Z", "+00:00").replace(" ", "T")) if s else None

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--db", default=os.path.expanduser("~/.archon/archon.db"))
    ap.add_argument("--since", default="1970-01-01", help="Archon time format: YYYY-MM-DD HH:MM")
    ap.add_argument("--prefix", default="claudex-")
    a = ap.parse_args()
    c = sqlite3.connect(f"file:{a.db}?mode=ro", uri=True)
    runs = c.execute("select id, workflow_name, status, started_at, completed_at, user_message from remote_agent_workflow_runs "
                     "where workflow_name like ? and started_at >= ? order by started_at", (a.prefix + "%", a.since)).fetchall()
    feats = defaultdict(lambda: {"runs": []})
    for rid, wf, status, t0, t1, msg in runs:
        m = re.match(r"FEATURE (\S+) ISSUE #(\d+) TIER (\w+)", msg or "")
        if not m:
            continue
        f = feats[m.group(1)]; f.update(feature=m.group(1), issue=int(m.group(2)), tier=m.group(3))
        run = {"run": rid, "workflow": wf, "status": status, "started": t0, "completed": t1, "nodes": {}, "loops": {}}
        for et, data in c.execute("select event_type, data from remote_agent_workflow_events where workflow_run_id=? order by id", (rid,)):
            d = json.loads(data)
            node = (d.get("node") or {}).get("id") or d.get("step") or d.get("nodeId")
            if et == "node_completed" and node:
                n = run["nodes"].setdefault(node, {"completed": 0, "ms": 0, "model": None, "tokens": None, "cost_usd": None, "output": None})
                n["completed"] += 1
                n["ms"] += (d.get("timing") or {}).get("durationMs") or d.get("duration_ms") or 0
                n["model"] = d.get("model") or n["model"]
                if d.get("tokens"): n["tokens"] = d["tokens"]
                if d.get("cost_usd") is not None: n["cost_usd"] = (n["cost_usd"] or 0) + d["cost_usd"]
                n["output"] = d.get("node_output")
            elif et == "loop_iteration_completed" and node:
                run["loops"][node] = run["loops"].get(node, 0) + 1
        feats[m.group(1)]["runs"].append(run)
    out = []
    for fid in sorted(feats):
        f = feats[fid]; rs = f["runs"]
        nodes = [(r, k, n) for r in rs for k, n in r["nodes"].items()]
        def out_json(n):
            try: return json.loads(n["output"]) if isinstance(n["output"], str) else n["output"]
            except Exception: return None
        checks = [out_json(n) for r, k, n in nodes if k in ("checks", "recheck")]
        failed_checks = sum(1 for o in checks if isinstance(o, dict) and o.get("ok") is False)
        clar = [out_json(n) for r, k, n in nodes if k == "clarify-ask"]
        starts = [ts(r["started"]) for r in rs if r["started"]]; ends = [ts(r["completed"]) for r in rs if r["completed"]]
        by_model = defaultdict(lambda: {"input": 0, "output": 0, "cost_usd": 0.0, "steps": 0})
        for r, k, n in nodes:
            if n["model"]:
                b = by_model[n["model"]]; b["steps"] += n["completed"]
                if n["tokens"]: b["input"] += n["tokens"].get("input", 0); b["output"] += n["tokens"].get("output", 0)
                if n["cost_usd"]: b["cost_usd"] += n["cost_usd"]
        out.append({
            "id": fid, "issue": f["issue"], "tier": f["tier"],
            "archon_runs": len(rs),
            "steps_run": sum(n["completed"] for r, k, n in nodes),
            "fix_rounds": sum(r["loops"].get("fix", 0) for r in rs) + sum(n["completed"] for r, k, n in nodes if r["workflow"].startswith(a.prefix + "cifix") and k == "fix"),
            "review_rounds": sum(n["completed"] for r, k, n in nodes if k in ("review", "review-2")),
            "failed_local_check_runs": failed_checks,
            "active_min": round(sum(n["ms"] for r, k, n in nodes if k not in WAIT) / 60000, 1),
            "wall_min": round((max(ends) - min(starts)).total_seconds() / 60, 1) if starts and ends else None,
            "cost_usd": round(sum(b["cost_usd"] for b in by_model.values()), 2),
            "gaps_at_clarify": sum(len(o.get("questions", [])) for o in clar if isinstance(o, dict)),
            "runs_failed_or_cancelled": sum(1 for r in rs if r["status"] in ("failed", "cancelled")),
            "by_model": {m: {**v, "cost_usd": round(v["cost_usd"], 2)} for m, v in by_model.items()},
            "runs": [{k: r[k] for k in ("run", "workflow", "status", "started", "completed")} for r in rs],
        })
    json.dump({"source": a.db, "generated_at": datetime.now(timezone.utc).isoformat(), "features": out}, __import__("sys").stdout, indent=1)

if __name__ == "__main__":
    main()
