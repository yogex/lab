# orchestrator-sim-claudex

A simulation of an SDLC engine where Claude Code orchestrates and Codex CLI does the build work, with Archon running the workflow. It built four features of a todo and calendar app (F1 to F4) and an eval engine, run on 2026-11-29 and 2026-11-30 in a Claude Code cloud session.

**Result:** F1 to F4 built and merged (#43, #44, #45, #46; F4 under the owner's delegation after a timing fix and a scripted test pass). Claude cost Archon recorded for the four features was $9.28; 308 of 308 Playwright test executions passed on the integration build. The independent verifier checked 79 claims: 54 Verified, 6 Unverified, 6 Contradicted, 13 Overstated, all answered in the report.

## How to read it

1. [SIMULATION-REPORT.md](SIMULATION-REPORT.md): what happened, with claim IDs, ending with the Learnings (what held, what broke, what to change next); then [EVIDENCE.md](EVIDENCE.md) for each claim's evidence.
2. [verification/FINDINGS.md](verification/FINDINGS.md): the independent verifier's findings.
3. [eval/SCORECARD.md](eval/SCORECARD.md) and [eval/METRICS.json](eval/METRICS.json): measured results; raw inputs in `eval/raw/`.
4. [decisions/SIMULATED.md](decisions/SIMULATED.md): every gate decision with its impact rating and who decided.
5. [readout/index.html](readout/index.html): a one-page interactive summary.
6. Design and plan: [harness/DESIGN.md](harness/DESIGN.md) (the harness as built), [PLAN.md](PLAN.md), [SKILLS-EVAL.md](SKILLS-EVAL.md); the run's brief is [INSTRUCTIONS.md](INSTRUCTIONS.md).

Paths in the report and ledger are relative to this folder.

## Layout

- `harness/`: the reusable engine (workflow templates, scripts, contracts, design, fixture, vendored Superpowers). No product names; CI checks this.
- `project/`: this repo's config (`claudex.json`) and hooks.
- `todo-cal/`: the app. `specs/`: Spec Kit specs and plans per feature. `briefs/`: the run messages for F1 to F4.
- `evidence/`: dry run, F0 smoke, friction log, screenshots. `state/`: checkpoints.

## Runs in place

Yes. From this folder, with the tools from `harness/bootstrap.sh`: `harness/scripts/checks.sh <out-dir>` runs the same checks as CI. Workflows are rendered from the config with `harness/scripts/render.sh` and run with `harness/scripts/run.sh <workflow> <checkout> <brief-file>`.

## CI

`.github/workflows/orchestrator-sim-claudex.yml` runs on pull requests into `simulation/claudex` or `master` that change this folder or the workflow file: the fixture smoke and product-name check, and the app checks.

## Re-run the verifier

Check the prompt is unchanged since its lock commit `2d8c586a1e4cd75b6fd947f3da8fdc795f8a2c4c`:

```bash
git diff --exit-code 2d8c586 -- orchestrator-sim-claudex/verification/VERIFIER_PROMPT.md
printf '%s  %s\n' 073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa orchestrator-sim-claudex/verification/VERIFIER_PROMPT.md | sha256sum --check
```

Then, from a clean checkout of this folder, start a fresh session with the file as its only prompt:

```bash
codex exec --sandbox workspace-write -c sandbox_workspace_write.network_access=true "$(cat verification/VERIFIER_PROMPT.md)"
```
