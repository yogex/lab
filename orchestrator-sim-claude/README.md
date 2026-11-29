# orchestrator-sim-claude

A record of one overnight simulation, run on 2026-11-29 (UTC). Claude Code drove a build engine (Archon v0.17.1 with Spec Kit) that built a small todo and calendar app in four features (F1 to F4), then an eval engine that measured it. An independent session audited the report.

Result: F1 to F3 were merged by the engine. F4 (sign-in, high tier) was left open for the owner, who merged it after the run (PR #13, commit a8e73e7).

## Start here

| File | What it is |
|---|---|
| `SIMULATION-REPORT.md` | The report. Every claim has an ID like [C12]. |
| `EVIDENCE.md` | One row per claim ID, pointing at its evidence. |
| `verification/FINDINGS.md` | The independent verifier's findings. Do not edit. |
| `eval/SCORECARD.md` | Per-feature numbers from Archon's run history, plus journeys and Lighthouse. |
| `decisions/SIMULATED.md`, `decisions/IMPACT.md` | Every gate answered by the simulated human, and each rated Low, Medium or High. |
| `evidence/` | Run records, CI notes, review outputs, screenshots. |
| `readout/claude-readout.html` | A one-page interactive readout. Open it in a browser. |
| `PREFLIGHT.md` | The preflight checks and the GO decision. |
| `CHECKPOINT.md` | Where the run stopped and the resume steps. |

## How to read the paths

This work was written when it was the root of its own branch. Paths inside the report, ledger and other files are relative to this folder, for example `evidence/ci/f1-pr9.txt` means `orchestrator-sim-claude/evidence/ci/f1-pr9.txt`. They were not rewritten, because the verifier checked that text.

## What this folder does and does not do

- **It is a frozen record, not a runnable project in place.** The workflows in `.archon/workflows/` hard-code root paths (`todo-cal/`, `specs/`, `scripts/`, and the old base branch name). Archon, Claude Code and Spec Kit also look for `.archon/`, `.claude/` and `.specify/` at a repository root. To re-run it, copy the contents of this folder to the root of a new repository. I have not tested that.
- **The app and its checks do run from here.** On 2026-11-29 `scripts/checks.sh` passed all six checks (install, typecheck, lint, unit, end-to-end, secret scan) from this folder, on Chromium only. WebKit runs only in CI.
- **CI:** `.github/workflows/orchestrator-sim-claude.yml` (at the repository root, because GitHub only runs workflows from there) runs the checks only when this folder changes.
- **`.github/ISSUE_TEMPLATE/` in this folder** is a reference copy. GitHub only reads issue templates from the repository root, so it has no effect here.

## Re-running the verifier

`verification/VERIFIER_PROMPT.md` names `SIMULATION-REPORT.md`, `EVIDENCE.md` and `verification/FINDINGS.md` by relative path. Start the verifier session inside this folder. The prompt has not changed since its lock commit 8e3f16f (sha256 `073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa`).

## History

No history was rewritten or squashed, so every commit SHA cited in the report and ledger still resolves. The move into this folder is a single commit of pure renames (e745eba). The screenshots, the decision-impact definition and the note about PR #13 were added after the independent verification, so the verifier did not check them.
