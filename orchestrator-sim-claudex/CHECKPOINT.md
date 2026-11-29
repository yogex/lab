# Checkpoint

**State:** Part A1 (preflight) done, GO in MODE A. Part A2 (harness) not started.

- Integration branch `simulation/claudex`. Verifier lock `2d8c586a1e4cd75b6fd947f3da8fdc795f8a2c4c`.
- GitHub objects created: issue #36 (probe, closed), label `sim:claudex`.
- Blocked on: the owner's permission to push harness and feature branches (proposed prefix `simulation/claudex-`). The brief needs one branch per feature and a harness PR.

## Resume

```bash
git fetch origin simulation/claudex && git switch simulation/claudex
printf '%s  %s\n' 073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa orchestrator-sim-claudex/verification/VERIFIER_PROMPT.md | sha256sum --check
codex login status   # if not logged in: codex login --device-auth, owner approves
archon doctor
```

Then start Part A2 (PLAN.md Phase 1).
