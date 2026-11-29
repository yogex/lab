# Codex SDLC and eval simulation

This folder records the Daylist todo and calendar exercise on `simulation/codex`. The amended brief produced a G1 GO in Mode B. The updated preflight and earlier strict preflight are both recorded in [PREFLIGHT.md](PREFLIGHT.md).

- [Checkpoint](CHECKPOINT.md) records gate transitions, existing GitHub objects and resume commands.
- [Simulation report](SIMULATION-REPORT.md) and [evidence ledger](EVIDENCE.md) explain the result. Their paths are relative to this folder.
- [Scorecard](eval/SCORECARD.md), [metrics](eval/METRICS.json) and the [interactive readout](readout/index.html) cover evaluation.
- [Simulated decisions](decisions/SIMULATED.md) and [pending decisions](decisions/PENDING.md) record gate choices.
- [Usage](USAGE.md) records session IDs and Archon timing.

## Run in place

Install Node 24.22.3, npm, Archon v0.17.1 with its matching Codex provider, Gitleaks v8.30.1, Python 3, jq and the matching Playwright browsers. Provide an authenticated `gh` account and a writable Archon state directory. Keep authentication outside Git.

From the repository root, run the same check used in CI.

```bash
npx --yes --package=playwright@1.65.1 playwright install chromium
bash orchestrator-sim-codex/scripts/checks.sh
```

CI uses native WebKit as well as Chromium. Its workflow runs for pull requests into `simulation/codex` or `master` that change this folder or the workflow itself. Checks create throwaway SQLite files and Payload secrets for the run. The issue template inside this folder is a reference for the engine.

The Archon wrapper supplies explicit subfolder discovery. Set `ARCHON_HOME` to the run's Archon directory and `SIM_STATE` to a stable absolute directory for each feature. Preserve both while a gate is paused.

```bash
cd orchestrator-sim-codex
scripts/rehearse.sh
scripts/feature-issue.sh F1 "$SIM_STATE"
scripts/archon.sh run codex-build --json
scripts/archon.sh attention <run-id>
scripts/archon.sh approve <run-id> '<recorded normal-tier decision>'
scripts/archon.sh run codex-ship --json
```

Use the recorded issue and worktree on resume. The ship workflow creates a restricted fresh review session. It requires an exact-head ruling on every acceptance criterion and each changed test file before PR creation. Mode B handoffs can keep specification and implementation moving while provider authentication is unavailable.

## Re-run verification

Resolve lock commit `16ac6745a9da0d5d5ca89b21a146d1c1652d02d8`. Check `git diff --exit-code` from that commit to the review head for `verification/VERIFIER_PROMPT.md` and confirm SHA-256 `073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa`. Run `scripts/run-verifier.sh` from a clean checkout to start a fresh, independently scoped verifier in this folder using the exact prompt bytes as its sole input. It needs read access to the repo and GitHub evidence and scoped write access for its findings. Preserve its findings verbatim.
