# Checkpoint

**State:** Part A2 (harness) built and smoke-tested on the fixture. Harness PR into `simulation/claudex` open for the owner. Part B not started.

- Integration branch `simulation/claudex`; harness branch `simulation/claudex-harness`. Verifier lock `2d8c586a1e4cd75b6fd947f3da8fdc795f8a2c4c`.
- F0 smoke: all four paths and an interrupt/resume pass ([evidence/f0-smoke.md](evidence/f0-smoke.md)); 7 harness bugs found and fixed.
- GitHub objects created so far: issue #36 (probe, closed), label `sim:claudex`, branches `simulation/claudex`, `simulation/claudex-harness`.
- Waiting on: the owner's review and merge of the harness PR.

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
