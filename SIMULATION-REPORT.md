# Simulation report

[Certain] Codex stopped in preflight after the scratch app built but its production SQLite database lacked the collection table. The Claude run proceeded under a documented preflight exception, merged the normal-tier features, and left high-tier sign-in open. Three consequential problems were the production migration prerequisite, weak parity between local and CI browser checks, and a generated CI secret reported in an earlier job log. Independent report verification did not run, so there are no verifier counts. [Evidence ledger](EVIDENCE.md)

## What ran

| Run | Setup | Result |
| --- | --- | --- |
| Codex | Codex CLI, `codex exec`, Archon Codex provider, `$speckit-<command>`, `AGENTS.md`. Archon v0.17.1 release binary, Spec Kit v1.4.5. | [Certain] NO-GO at the SQLite startup probe. Archon prompt succeeded in Mode A after CLI reauthentication. Fresh headless session passed its smoke test. Feature, eval, and verifier stages did not run. |
| Claude | Claude Code, `claude -p`, Archon Claude provider, `/speckit-<command>`, `AGENTS.md` and `CLAUDE.md`. Archon v0.17.1 source install, Spec Kit 1.4.6.dev0. | [Certain] Recorded GO in Mode A with GitHub CLI and local WebKit substitutions. The original checklist would mark those required checks failed. Fresh verifier session passed its smoke test. |

[Codex preflight archive](evidence/archive/codex-preflight.md) · [Claude preflight](PREFLIGHT.md)

## Claude build and review

| Feature | Recorded outcome |
| --- | --- |
| F1, todo list | [Certain] Merged. Archon bootstrap needed retries. The reviewer raised a migration concern when migration snapshots were omitted from its diff. [PR #9](https://github.com/yogex/lab/pull/9) |
| F2, due dates and calendar | [Certain] Merged. An included workflow namespaced the review output, so the verdict lookup failed and the checks and review were rerun. A WebKit flake surfaced later despite green PR CI. [PR #10](https://github.com/yogex/lab/pull/10) |
| F3, responsive journeys | [Certain] Merged after a CI-only fix round. The run paused on a usage limit and later encountered WebKit failures in CI. [PR #11](https://github.com/yogex/lab/pull/11) |
| F4, sign-in and owner isolation | [Certain] Open and unmerged. The saved review approved it and CI evidence records a green run. High-tier acceptance remains with the user. [PR #13](https://github.com/yogex/lab/pull/13) |

The feature step records, simulated decisions and friction timings are in the existing branch evidence. The Codex approval was a simulated approval of an echo-only probe. [Run index](evidence/archon/runs/index.csv) · [Simulated decisions](decisions/SIMULATED.md) · [Friction log](evidence/friction-log.md) · [Redacted log](evidence/archive/redacted-run-log.txt)

## Eval and changes before reuse

[Certain] Archon ran bash, a human approval gate, and a provider prompt in the Codex probes. The Claude branch records eval attempts, including an attempt that picked up stale scripts from its base checkout. The branch had no final scorecard or independent findings when this archive was prepared. [Likely] Archon can run the eval jobs, with a pinned checkout for scripts and explicit tests that the scorecard was written. These runs leave full eval completion unverified. [Run records](evidence/runs/run-ids.txt) · [Friction log](evidence/friction-log.md)

| Before | After | Why |
| --- | --- | --- |
| A generated CI secret was reported in a job log. | Mask values before exporting them or invoking checks. | File scans alone cannot catch runtime log disclosure. |
| The Codex scratch app started with an empty SQLite schema. | Apply migrations and require a production-mode collection read. | A green build alone leaves runtime schema defects undetected. |
| Claude's local checks lacked WebKit and CI later found a flake. | Make the browser matrix visible at the gate and retain redacted traces on CI failure. | Green local Chromium results leave phone WebKit behavior untested. |
| Included node IDs and stale checkout scripts broke workflow handoffs. | Validate runtime output keys and log the workflow and script source commits. | Workflow validation and run evidence can expose mismatched wiring earlier. |
| Standalone auth and usage limits interrupted unattended work. | Run real provider smoke tests and checkpoint before every agent stage. | Operator recovery can start from a recorded state. |

[Likely] Use a phone for issue review, CI status, and concise approval decisions. Use a larger screen for reviewing diffs and migrations or diagnosing workflow transcripts. This was an assessment from the artifacts, with no phone operator usability test recorded.

## Verification

No independent findings or author response were produced. This archive records observed results and labels inferred changes separately. [Evidence ledger](EVIDENCE.md)
