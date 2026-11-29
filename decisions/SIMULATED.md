# Simulated human decisions

The human was asleep. Each gate, clarify question and merge decision below was made by the agent acting as a SIMULATED HUMAN, choosing the sensible default. **Every row needs your confirm or overturn.**

| # | When (UTC) | Feature | Gate / question | Choice | Reason | Archon run |
|---|---|---|---|---|---|---|
| D0 | 2026-11-29 03:30 | harness | Which branch do feature PRs merge into? | New integration branch `simulation/claude` (cut from `master` at 301078a); `master` untouched | Issue #3 shows a parallel Codex simulation in this repo using `simulation/codex`. A separate base avoids collisions and keeps your default branch clean. | n/a |
| D1 | 2026-11-29 03:30 | harness | Merge the harness PR #4 (CI, checks, constitution, Archon workflow, app skeleton) into `simulation/claude` before F1 | merge after CI green | Archon cuts feature worktrees from the base branch and reads workflow definitions from it, and CI must exist there. | n/a |
