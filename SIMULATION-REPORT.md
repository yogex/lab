# Codex simulation report

## Summary

- [C1] **NO-GO at preflight.** The Codex feature run stopped before implementation, including F4. F4 still requires human review if built in a later run.
- [C2] The non-interactive Payload scaffold and migration passed. Next.js served the migrated collection in production mode, and Chromium passed.
- [C3] Required checks for WebKit and the original verifier lock remained blocked.

## Setup used

- [C4] Codex CLI used Archon's `codex` provider. The archived Archon v0.17.1 prompt smoke test supported Mode A. Spec Kit v1.4.5 loaded its Codex skill. These version numbers are recorded in the original run.
- [C5] The resume used `simulation/codex`, Node v24.22.3, npm 11.19.1, Payload 3.94.2 and the generated app's Next.js 16.4.6. Versions were observed in command output.

## Timeline

- [C6] The archived run first recovered from GitHub and Codex CLI authentication failures. The Next.js production smoke test subsequently failed on a missing SQLite collection table. The archived Actions probe completed successfully.
- [C2] On 2026-11-29 UTC, the resume ran the scaffold, applied the migration without prompts or a TTY, built the generated app, and verified the production API read.
- [C3] The follow-up fetched native dependencies into the workspace and reran the smoke test. WebKit still failed its native dependency check. GitHub rejected a direct fetch of the original verifier lock SHA.
- [C7] Per-step duration, tokens and cost are N/A. The original Archon database and orchestrator usage counters were unavailable. The resume and wrap-up each used their orchestrating Codex session without spawning another model session or an Archon run.

## Simulated decisions and approvals

- [C8] The archived Archon approval was an echo-only smoke test. The recorded gate answer and rating are in [decisions/SIMULATED.md](decisions/SIMULATED.md) and [decisions/IMPACT.md](decisions/IMPACT.md).

## Checks (failures, fix rounds, what slipped through)

- [C6] The production build initially failed on its module setting. After that fix the build succeeded, but the production collection read failed because the schema had not been migrated.
- [C2] The recovery applied the SQLite migration before production startup. The generated app returned HTTP 200 with an empty collection response. The HTTP status was measured. Chromium verified the same response.
- [C3] The WebKit launch and original prompt comparison never passed. [C1] Feature fix rounds and slips are N/A because feature work did not start.

## Review quality

- [C1] N/A. No Codex feature review or independent report verification took place.

## Harness friction, ranked by time lost

- [C7] N/A. Comparable timings were unavailable. [C3] The unresolved blockers were WebKit dependencies and the verifier lock. [C9] Following the strict stop, invalid `gh` authentication blocks publishing and remote cleanup.

## Eval engine: can Archon carry it?

- [C4] The Archon bash, approval and Codex prompt probes passed in the original run. [C1] Eval capacity is N/A because the Codex eval did not run. [C10] **Likely, judgement:** run a full dry run with the PR, CI-watching and merge operations as Archon bash steps using authenticated `gh`.

## Phone vs proper screen

- [C10] **Likely, judgement:** a phone is adequate for reading the gate outcome. Use a larger screen for dependency logs, the verifier prompt comparison and high-tier review.

## Top 5 changes before using this on a real startup

| Confidence | Before | After | Why |
| --- | --- | --- | --- |
| Certain [C11] | Production built with a missing schema. | Apply migrations before starting production and assert the collection response. | Compilation alone leaves database access untested. |
| Certain [C11] | The WebKit binary downloaded but failed to launch. | Install native Playwright dependencies in the runtime image and run the actual local headless check. | A download establishes availability of the browser archive. |
| Certain [C11] | The original lock commit existed only in the previous workspace. | Preserve the lock SHA in a reachable ref or a restorable bundle. | The prompt comparison needs the exact original commit. |
| Likely [C11] | Historical and resume usage reports have gaps. | Record per-session counters before the workspace is discarded. | Orchestrator usage and Archon usage both contribute to the run. |
| Likely [C11] | The archive provides preflight Actions evidence and current `gh` authentication fails. | Prove authenticated PR, watch and merge commands inside disposable Archon bash steps. | The shipping workflow depends on that execution path. |

## Verification

- [C4] The fresh-process verifier smoke prompt passed in the archived run. [C3] The locked prompt comparison is blocked. [C1] Independent report findings are N/A because the verifier did not review this report.

## Author's response

- [C1] The strict gate stands. Preserve the preflight outcome and leave feature work, eval and F4 review pending. [C10] **Likely, judgement:** resume only after the exact lock is restored and WebKit passes in the simulation runtime. [C9] Remote publication and cleanup also require working `gh` authentication.
