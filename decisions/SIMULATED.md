# Simulated human decisions

The human was asleep. Each gate, clarify question and merge decision below was made by the agent acting as a SIMULATED HUMAN, choosing the sensible default. **Every row needs your confirm or overturn.**

| # | When (UTC) | Feature | Gate / question | Choice | Reason | Archon run |
|---|---|---|---|---|---|---|
| D0 | 2026-11-29 | harness | Merge the harness PR (CI, checks, constitution, Archon workflow, app skeleton) into `master` before F1 | merge after CI green | Archon cuts feature worktrees from `master` and reads workflow definitions from it, and CI must exist on `master` for PR checks. Without this the per-feature PR flow cannot run. | n/a |
