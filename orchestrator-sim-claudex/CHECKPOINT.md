# Checkpoint

**State:** Part B started 2026-11-30 07:58 UTC after the owner merged harness PR #37 (`d770b54`). Issues: F1 #38, F2 #39, F3 #40, F4 #41 (high). Briefs in `briefs/`.

- Integration branch `simulation/claudex`; harness branch `simulation/claudex-harness`. Verifier lock `2d8c586a1e4cd75b6fd947f3da8fdc795f8a2c4c`.
- F0 smoke: all four paths and an interrupt/resume pass ([evidence/f0-smoke.md](evidence/f0-smoke.md)); 7 harness bugs found and fixed.
- GitHub objects created so far: issue #36 (probe, closed), label `sim:claudex`, branches `simulation/claudex`, `simulation/claudex-harness`.
- GitHub access is now `gh api` REST only (GraphQL refused); the forge adapter writes request files and the orchestrator carries them out with `gh api`.

## Start Part B (after the harness PR is merged)

```bash
cd /home/user/lab && git fetch origin simulation/claudex && git switch simulation/claudex && git pull --ff-only
printf '%s  %s\n' 073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa orchestrator-sim-claudex/verification/VERIFIER_PROMPT.md | sha256sum --check
codex login status            # if not logged in: codex login --device-auth (owner approves)
archon doctor
cd orchestrator-sim-claudex && unset CLAUDEX_CONFIG   # use project/claudex.json
```

Then, per INSTRUCTIONS.md Part B1: open issues F1 to F4 (label `sim:claudex`) from `../orchestrator-sim-claude/evidence/runs/f1.txt` to `f4.txt`, write each brief (first line `FEATURE F<n> ISSUE #<n> TIER <tier>`), and for each feature in order:

```bash
WT=$(harness/scripts/feature.sh start F1)                       # or: start F2 simulation/claudex-f1 (stacked)
harness/scripts/run.sh claudex-design-normal "$WT" <brief-file>  # answer clarify and spec gates
harness/scripts/run.sh claudex-build-normal  "$WT" <brief-file>  # re-run after each settled gap
harness/scripts/run.sh claudex-ship-normal   "$WT" <brief-file>  # PR, CI, merge gates
```

F4 uses the `-high` workflows and is never merged.
