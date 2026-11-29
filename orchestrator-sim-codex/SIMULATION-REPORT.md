# Simulation report

## Summary

The updated preflight gave **GO in Mode B**. The three biggest problems were Codex token refresh blocking the fresh reviewer, two F1 check failures consuming its fix budget, and the local WebKit dependency gap. Independent verification counts are N/A. [C1] [C2] [C3] [C4]

F1 produced a green candidate. F2 and F3 reached their specification dependency gates. F4 parked before specification approval. The integration branch contains the harness, baseline app and evidence. No feature PR opened or merged. [C2] [C5] [C6] [C7]

## Setup used

The run used current master `ea83947350278b3149e28dad0926c05607d6d8c4`, the earlier verifier lock `16ac6745a9da0d5d5ca89b21a146d1c1652d02d8`, Codex CLI 0.172.0-alpha.2, Archon v0.17.1 and Spec Kit v1.4.5. The app uses Next.js 16.4.6, Payload 3.94.2 and SQLite with npm and Playwright 1.65.1. [C1] [C8]

## Timeline

| Stage | Event |
|---|---|
| G1 | Fresh smoke began at 20:54:14 UTC. Native WebKit CI smoke completed with success. The revised brief permitted Mode B. [C1] [C4] |
| G2 | Archon dry-ran all four workflows. A live local build fixture resumed at the same run ID and was rejected before implementation. The shared baseline check passed. [C9] |
| G3 | F1 finished its final local checks and stopped at blocked review. F2 and F3 preserved spec-only branches. F4 reached the high-impact park. [C2] [C3] [C5] [C6] |
| G4 | Archon evaluated the integrated production baseline and produced its scorecard, metrics and GitHub issue. [C7] |
| G5 | Captured Chromium proof for the integrated baseline and the separate F1 candidate. Independent verification remains pending. [C10] [C11] |

## Simulated decisions and approvals (with impact counts and any parked decisions)

Answered decisions. **7 low, 4 medium, 0 high.** One additional high-impact decision was parked on F4. The F1 spec approval was medium. The F1 second test repair retained its assertion and required a fresh reviewer ruling. The F2 and F3 specification decisions stopped those features on unmet dependencies. F4's access-design question, options, recommendation and human test checklist are in the pending decision record. [C6] [C12]

## Checks (failures, fix rounds, what slipped past)

The first F1 attempt stopped on TypeScript TS7006 in the Payload title validator. The first fix added the missing type. The next attempt reached Playwright, where the alert locator matched both the app message and Next's route announcer. The final fix scoped the locator to the named app region. On the third attempt, all six check categories passed. Playwright recorded eight passes with no unexpected failures, skips or flakes. Four were F1 CRUD repetitions and four were baseline repetitions. F1 used its two permitted fix rounds. Its candidate had no feature CI or WebKit result. [C2] [C3]

The baseline lint setup initially used a compatibility layer with Next's native flat config and failed. The retry used the flat exports and passed. The live runtime confirmed Chromium, while native WebKit passed the disposable GitHub Actions smoke. [C4] [C9]

## Review quality

The fresh, tool-restricted reviewer received an exact-head pack with the issue, specification, diff, check results and changed test paths. Its standalone Codex turn stopped during token refresh. No criterion or changed-test ruling resulted. The ship workflow stopped before PR creation. Stubbed green and rejected routes demonstrate control flow. [C2] [C9] [C13]

## Harness friction, ranked by time lost

| Friction | Measured window | Effect |
|---|---:|---|
| F1 failed checks | 153.3 s across two check nodes | Two fixes before the green candidate. [C3] |
| Disposable WebKit CI | 56 s from recorded start to terminal update | Confirmed the allowed CI substitute. [C4] |
| Fresh reviewer authentication | 1.5 s in the review node | Authentication remains a release blocker. [C2] |

These windows measure observed steps. The duration of unresolved authentication is N/A. Local harness failures and elapsed data are recorded separately from the other run. [C2] [C14]

## Eval engine: can Archon carry it?

Archon ran the build, check, gate and eval operations. It read its SQLite run history, measured the integrated build and produced the scorecard and metrics. The orchestrating Codex session performed Mode B specifications, implementation, decisions, evidence curation and Chromium proof capture. Baseline results, candidate results and rehearsal traces have separate records. [C7] [C9] [C14]

The integrated production baseline passed four Chromium smoke repetitions and had zero product journeys. Mobile Lighthouse scored the baseline homepage 97/100 for performance and 100/100 for accessibility. [C7]

The Claude reference operated in Mode A and merged F1–F3, with F4 left open for the owner. Its integrated scorecard reports 160 expected Playwright results. It covers different code, includes different test inventories and relied on different manual GitHub and gate interventions. The F4 PR was merged by the owner after the Claude run. The two runs do not support a speed or cost ranking. [C15]

## Phone vs proper screen

Integrated baseline screenshots show the shell at 1440 × 900 and 375 × 812. The F1 candidate shows the same sample todos and strikethrough state at both sizes. F2 calendar, F3 overflow and target-size journeys, and the F4 signed-out and two-user isolation scenarios remain unavailable. [C5] [C6] [C10]

## Top 5 changes before using this on a real startup

| Confidence | Before | After | Why |
|---|---|---|---|
| Certain | CLI startup and Doctor passed while provider turns failed. | Require a successful fresh model turn and scoped reviewer check at launch. | Catch the authentication failure before feature work. [C1] [C2] |
| Likely | An unscoped accessibility locator matched two alerts. | Add a component-scope rule for assertions on shared accessibility roles. | Preserve the intended user-visible assertion. [C3] |
| Likely | Browser coverage differed across local and CI runs. | Provision matching native WebKit dependencies or publish the CI-only boundary in every run. | Make the coverage visible before release. [C4] |
| Certain | The updated brief allowed Mode B handoffs, and fresh review still depended on provider login. | Keep a fresh authenticated reviewer as an explicit independent dependency of Mode B. | Preserve the merge condition when the build agent is substituted. [C2] [C13] |
| Likely | An isolated subagent replied to a readiness marker. | Prepare a verifier execution boundary with write access limited to its findings and required Git metadata. | Enable a targeted audit from the original locked prompt. [C11] |

## Screenshots

Captured after G3 with headless Chromium using fresh sample data. The integrated baseline was evaluated at `451cdea47d8bd884368d83c181cbf96e627c3771`. The separate F1 candidate was captured at `75dcead66b8590f5dcd71c8582a5d210dfff76c4`. The screenshot script and SHA-256 manifest are included. [C10]

## Verification

**Pending.** The verifier prompt was checked against its lock commit and its expected SHA-256. A fresh readiness subagent ran in G1. The final standalone verifier received the exact locked prompt through a scoped tool configuration and failed during provider token refresh. Verified, overstated, contradicted, unverified and omission counts are all N/A. [C11]

## Author's response

No independent findings or omissions are available to answer. This report, the readout and subsequent handoff are unchecked by an independent verifier. [C11]
