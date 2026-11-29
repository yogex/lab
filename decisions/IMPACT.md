# Decision impact

Each row of `decisions/SIMULATED.md` rated against the definition in SIMULATION-REPORT.md ("Decision impact"). Rated after the run, on 2026-11-29. The first 25 rows (D0 to D25) were answered with no such definition; D26 to D28 were added after verification.

Rules, in order: (1) it touches sign-in, sessions, access to someone's data, secrets or personal data: High. (2) it is hard to undo after merge, or approves or merges high-tier work: High. (3) it changes behaviour users depend on, the data model, or the engine's checks, reviews or gates: Medium. Otherwise Low. When unsure, rate one level up.

| Row | Impact | Why |
|---|---|---|
| D0 | Medium | Changes where the engine merges; one PR undoes it. |
| D1 | Medium | Lands the engine's own checks, CI and workflow. |
| D2 | Medium | Input validation behaviour users hit. |
| D3 | Medium | Save-then-update behaviour users depend on. |
| D4 | Low | Ordering tie-break for same-time todos. |
| D5 | Medium | Approves scope and schema for a normal-tier feature. |
| D6 | Medium | Releases a normal-tier feature; a revert PR undoes it. |
| D7 | Low | Which cells show dimmed days. |
| D8 | Low | Layout choice for long titles. |
| D9 | Low | Date display format. |
| D10 | Medium | Approves scope and schema for a normal-tier feature. |
| D11 | Medium | Releases a normal-tier feature; a revert PR undoes it. |
| D12 | Medium | Changes what the phone calendar shows and how it is used. |
| D13 | Medium | Adds a URL parameter and interaction. |
| D14 | Low | Same panel at every size; no new behaviour. |
| D15 | Medium | Approves scope for a normal-tier feature. |
| D16 | Medium | Chooses the engine's response to a CI failure. |
| D17 | Medium | Accepts an edit to a test during a fix round. |
| D18 | Medium | Releases a normal-tier feature; a revert PR undoes it. |
| D19 | High | Sign-in lockout (question 1: sign-in). |
| D20 | High | Session length (question 1: sessions). |
| D21 | High | Who can open /admin (question 1: access). |
| D22 | High | What happens to a deleted user's data (question 1: personal data). |
| D23 | High | Password rules on the server (question 1: sign-in). |
| D24 | High | Approves a high-tier feature (question 2). |
| D25 | High | Merge gate of a high-tier feature (question 2). The answer was set by rule. |
| D26 | Medium | Lands engine changes mid-run. |
| D27 | Medium | Lands engine changes before the final eval. |
| D28 | Low | Mechanical replies: a PR number or CI result. No judgement. |

Counts: 7 High, 16 Medium, 6 Low, 29 rows.
