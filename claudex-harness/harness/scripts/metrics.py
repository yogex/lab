#!/usr/bin/env python3
"""Per-feature metrics from Archon's run history (read-only).

Usage: metrics.py [--db PATH] [--since ISO] [--prefix claudex-] [--project NAME] [--path DIR ...]
                  [--weekly] [--decisions] > history.json
Runs are grouped by the brief's first line, "FEATURE <id> ISSUE #<n> TIER <tier>". Archon's database is per
machine and holds every product run there, and two products can both have an F1: --path keeps only runs
whose working folder is under one of the given folders (the project's checkout and its worktree folder,
`feature.sh root`). Without --path every claudex run counts, and the output says "scope": "all".
--project names the product; each feature then also gets "key": "<project>:<id>".
Every number comes from Archon's own records; missing values are null, never estimated.

Each feature has a "verify" block from the ship verifier nodes: 2a outcomes by reason, judge
calls, drafts caused by the verifier and by the 2b judge, and runs it stopped. --weekly adds
the same counts per ISO week of the run start. --decisions adds, for features the judge
turned into drafts, the owner's label decision (forge.sh owner-decision on the branch in
state/<feature>.json): it measures how often the judge was right, and so whether 2b should
keep running on every PR.
"""
import argparse, json, os, re, sqlite3, subprocess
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
    ap.add_argument("--weekly", action="store_true", help="add verifier counts per ISO week")
    ap.add_argument("--decisions", action="store_true", help="look up owner decisions on judge drafts (needs gh)")
    ap.add_argument("--project", default=None, help="product name, for project-qualified feature keys")
    ap.add_argument("--path", action="append", default=[], help="keep runs whose working folder is under DIR (repeatable)")
    a = ap.parse_args()
    c = sqlite3.connect(f"file:{a.db}?mode=ro", uri=True)
    cols = {r[1] for r in c.execute("pragma table_info(remote_agent_workflow_runs)")}
    if a.path and "working_path" not in cols:
        raise SystemExit("metrics: --path given but this Archon database records no working_path; can't scope runs")
    wp = "working_path" if "working_path" in cols else "null"
    runs = c.execute(f"select id, workflow_name, status, started_at, completed_at, user_message, {wp} from remote_agent_workflow_runs "
                     "where workflow_name like ? and started_at >= ? order by started_at", (a.prefix + "%", a.since)).fetchall()
    roots = [os.path.realpath(p) for p in a.path]
    def in_scope(w):
        if not roots: return True
        if not w: return False
        w = os.path.realpath(w)
        return any(w == r or w.startswith(r.rstrip(os.sep) + os.sep) for r in roots)
    feats = defaultdict(lambda: {"runs": []})
    for rid, wf, status, t0, t1, msg, wpath in runs:
        if not in_scope(wpath):
            continue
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
        ver = verify_counts([(r, k, n, out_json(n)) for r, k, n in nodes])
        if a.decisions and ver["drafts_by_judge"]:
            ver["owner_decision"] = owner_decision(fid)
        out.append({
            "id": fid, **({"key": f"{a.project}:{fid}"} if a.project else {}), "issue": f["issue"], "tier": f["tier"], "verify": ver,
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
    res = {"source": a.db, "generated_at": datetime.now(timezone.utc).isoformat(),
           "project": a.project, "scope": roots or "all", "features": out}
    if a.weekly:
        weeks = defaultdict(list)
        for fid in feats:
            for r in feats[fid]["runs"]:
                if r["started"]:
                    y, w, _ = ts(r["started"]).isocalendar()
                    weeks["%d-W%02d" % (y, w)] += [(r, k, n, None) for k, n in r["nodes"].items()]
        res["weekly"] = []
        for wk in sorted(weeks):
            rows = [(r, k, n, (json.loads(n["output"]) if isinstance(n["output"], str) else n["output"]) if n["output"] else None)
                    for r, k, n, _ in weeks[wk]]
            c = verify_counts(rows); c["week"] = wk
            if a.decisions:
                dec = [f["verify"].get("owner_decision") for f in out if f["verify"].get("owner_decision")
                       and any(ts(x["started"]).isocalendar()[:2] == tuple(map(int, wk.split("-W"))) for x in f["runs"] if x["started"])]
                c["owner_accept"] = sum(1 for d in dec if d == "accept"); c["owner_rework"] = sum(1 for d in dec if d == "rework")
            res["weekly"].append(c)
    json.dump(res, __import__("sys").stdout, indent=1)

def verify_counts(rows):
    """Verifier counts from (run, node id, node record, parsed output) rows."""
    v = {"gate_runs": 0, "base_by_reason": defaultdict(int), "judge_calls": 0,
         "drafts_by_verifier": 0, "drafts_by_judge": 0, "stops": 0}
    for r, k, n, o in rows:
        if k == "verify-base" and isinstance(o, dict):
            for reason, cnt in (o.get("by_reason") or {}).items(): v["base_by_reason"][reason] += cnt
        elif k == "verify-judge":
            v["judge_calls"] += n["completed"]
        elif k == "verify-gate" and isinstance(o, dict):
            v["gate_runs"] += 1
            if o.get("handoff") == "stop": v["stops"] += 1
            if o.get("handoff") == "draft" and o.get("draft_reason") == "verifier":
                v["drafts_by_verifier"] += 1
                if any(str(x).startswith("2b:") for x in o.get("reasons") or []): v["drafts_by_judge"] += 1
    v["base_by_reason"] = dict(v["base_by_reason"])
    return v

def owner_decision(fid):
    """The owner's label decision on the feature's PR, or None if it can't be read."""
    here = os.path.dirname(os.path.abspath(__file__))
    root = os.environ.get("CLAUDEX_ROOT") or os.path.dirname(os.path.dirname(here))
    try:
        branch = json.load(open(os.path.join(root, "state", fid + ".json")))["branch"]
        p = subprocess.run([os.path.join(here, "forge.sh"), "owner-decision", branch], capture_output=True, text=True, timeout=60)
        return json.loads(p.stdout)["decision"] if p.returncode == 0 else None
    except Exception:
        return None

if __name__ == "__main__":
    main()
