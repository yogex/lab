#!/usr/bin/env python3
"""Render eval/SCORECARD.md and eval/METRICS.json from measured inputs only.

Usage: scorecard.py --history H --ci C --e2e E --lighthouse L --out DIR [--agent codex --orchestrator claude] [--extra X.json]
Inputs: metrics.py output, ci-history.sh output, the Playwright JSON report, lighthouse.sh summary.
--extra merges run-level fields the orchestrator measured elsewhere (preflight, verification, gaps).
"""
import argparse, json, os

def load(p, default):
    try:
        with open(p) as f: return json.load(f)
    except Exception: return default

def e2e_counts(rep):
    s = (rep or {}).get("stats") or {}
    if not s: return None
    return {"passed": s.get("expected", 0), "failed": s.get("unexpected", 0), "flaky": s.get("flaky", 0), "skipped": s.get("skipped", 0)}

def main():
    ap = argparse.ArgumentParser()
    for k in ("history", "ci", "e2e", "lighthouse", "out", "extra"): ap.add_argument("--" + k)
    ap.add_argument("--agent", default="codex"); ap.add_argument("--orchestrator", default="claude")
    a = ap.parse_args()
    hist = load(a.history, {"features": []}); ci = load(a.ci, []); rep = load(a.e2e, None); lh = load(a.lighthouse, []); extra = load(a.extra, {})
    ci_by_issue = {}
    for pr in ci:
        ci_by_issue.setdefault(pr.get("branch"), pr)
    feats = []
    for f in hist["features"]:
        pr = next((p for p in ci if p.get("branch", "").endswith("-" + f["id"].lower())), None)
        first_clean = f["runs_failed_or_cancelled"] == 0 and f["fix_rounds"] == 0 and f["review_rounds"] <= 1 and (pr or {}).get("failed_ci_runs", 0) == 0
        feats.append({"id": f["id"], "issue": f["issue"], "tier": f["tier"], "pr": (pr or {}).get("number"), "merged": bool((pr or {}).get("merged")),
                      "archon_runs": f["archon_runs"], "steps_run": f["steps_run"], "fix_rounds": f["fix_rounds"], "review_rounds": f["review_rounds"],
                      "failed_local_check_runs": f["failed_local_check_runs"], "failed_ci_runs": (pr or {}).get("failed_ci_runs"),
                      "active_min": f["active_min"], "wall_min": f["wall_min"], "cost_usd": f["cost_usd"], "first_run_clean": first_clean,
                      "tests_passed": None, "gaps_at_clarify": f["gaps_at_clarify"], "by_model": f["by_model"]})
    e2e = e2e_counts(rep)
    m = {"agent": a.agent, "orchestrator": a.orchestrator, **{k: v for k, v in extra.items() if k not in ("run",)},
         "features": feats,
         "eval": {"journeys_passed": (e2e or {}).get("passed"), "journeys_total": (sum(e2e.values()) if e2e else None),
                  "journeys_flaky": (e2e or {}).get("flaky"), "lighthouse": lh},
         "run": extra.get("run", {})}
    os.makedirs(a.out, exist_ok=True)
    json.dump(m, open(os.path.join(a.out, "METRICS.json"), "w"), indent=1)
    L = ["# Eval scorecard", "", "Every number is measured: Archon's run history, the GitHub REST API, the Playwright JSON report, Lighthouse. Missing values are N/A.", ""]
    L += ["## Build engine, per feature", "", "| Feature | Tier | PR | Merged | Archon runs | Steps | Fix rounds | Review rounds | Failed local checks | Failed CI runs | Active min | Wall min | Claude cost (USD) | First run clean | Clarify questions |", "|" + "---|" * 15]
    for f in feats:
        L.append(f"| {f['id']} (#{f['issue']}) | {f['tier']} | {('#'+str(f['pr'])) if f['pr'] else 'N/A'} | {'yes' if f['merged'] else 'no'} | {f['archon_runs']} | {f['steps_run']} | {f['fix_rounds']} | {f['review_rounds']} | {f['failed_local_check_runs']} | {f['failed_ci_runs'] if f['failed_ci_runs'] is not None else 'N/A'} | {f['active_min']} | {f['wall_min']} | {f['cost_usd']:.2f} | {'yes' if f['first_run_clean'] else 'no'} | {f['gaps_at_clarify']} |")
    L += ["", "## Tokens and cost by model", "", "| Feature | Model | Steps | Input tokens | Output tokens | Cost (USD) |", "|---|---|---|---|---|---|"]
    for f in feats:
        for mod, b in sorted(f["by_model"].items()):
            L.append(f"| {f['id']} | {mod} | {b['steps']} | {b['input']:,} | {b['output']:,} | {b['cost_usd']:.2f}{' (not billed per token)' if b['cost_usd'] == 0 and mod.startswith('gpt') else ''} |")
    L += ["", "## Journeys (Playwright, against a production build of the integration branch)", ""]
    L.append(f"Passed {e2e['passed']}, failed {e2e['failed']}, flaky {e2e['flaky']}, skipped {e2e['skipped']}." if e2e else "N/A")
    L += ["", "## Lighthouse", "", "| Page | Form | Performance | Accessibility | Best practices |", "|---|---|---|---|---|"]
    for r in lh: L.append(f"| {r['page']} | {r['form']} | {r['perf']} | {r['a11y']} | {r['best_practices']} |")
    if not lh: L.append("| N/A | | | | |")
    open(os.path.join(a.out, "SCORECARD.md"), "w").write("\n".join(L) + "\n")
    print(json.dumps({"features": len(feats), "journeys": e2e, "lighthouse": len(lh)}))

if __name__ == "__main__":
    main()
