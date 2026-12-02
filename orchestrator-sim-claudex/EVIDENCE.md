# Claim ledger

Every claim in `SIMULATION-REPORT.md` has an ID here. Paths are relative to this folder. "Archon run" IDs are in `eval/raw/history.json` (exported from `~/.archon/archon.db`, which is local and not committed). PRs and issues are on yogex/lab.

| ID | Statement | Evidence |
|---|---|---|
| C1 | F1, F2 and F3 were built by the engine and merged into `simulation/claudex` (PRs #43, #44, #45). | PRs #43, #44, #45 (merged); `eval/SCORECARD.md` "Merged" column |
| C2 | F4 (high tier) has PR #46 open with a test checklist; the engine did not merge it. | PR #46; `decisions/SIMULATED.md` D31 |
| C3 | Archon ran every step (MODE A): Claude nodes for spec, plan, review and triage; Codex nodes for build, fix and address. | `eval/raw/history.json` `by_model` per feature; `PREFLIGHT.md` |
| C4 | Claude cost Archon recorded for F1 to F4 was $0.86, $0.88, $0.83 and $5.71 ($8.28 in total). Codex nodes record tokens only. | `eval/SCORECARD.md`; `eval/METRICS.json` |
| C5 | Codex used 8.7 to 16.1 million input tokens per feature's build step, most of them cached. | `eval/SCORECARD.md` tokens table; `eval/raw/history.json` |
| C6 | All 220 Playwright journeys passed against a production build of the integration branch, with 0 flaky and 0 skipped. | `eval/SCORECARD.md` Journeys; `eval/raw/e2e-stats.json`; scorecard issue #47 |
| C7 | Lighthouse scored 96 to 100 for performance, accessibility and best practices on `/` and `/calendar`, mobile and desktop. | `eval/SCORECARD.md` Lighthouse; `eval/raw/lighthouse.json` |
| C8 | 32 decisions were logged: 13 High, 11 Medium, 8 Low. | `decisions/SIMULATED.md` D0 to D31 |
| C9 | The owner answered 11 of the 13 High decisions (corrected from 12 in the post-run review); D31 (never merge F4) was set by rule; D30 was taken by the orchestrator and reported. | `decisions/SIMULATED.md` "Decided by" column |
| C10 | 4 questions were rated High only by the keyword rule ("delete" twice, "accessible", "admin"). | `decisions/SIMULATED.md` D8, D14, D20, D21; `evidence/friction-log.md` |
| C11 | Clarify steps raised 18 questions (F1 4, F2 5, F3 5, F4 4); no feature raised a gap during the build. | `eval/SCORECARD.md` "Clarify questions"; `state/F*.json` on each feature branch (`gaps_mid_build: 0`) |
| C12 | F1 and F3 passed local checks on the first round; F2 needed one fix round for a WebKit failure; F4 needed one after merging F3. | `eval/SCORECARD.md` fix rounds and failed local checks; ship runs `cec0efcb`, `3f2bd1c9`, `9b20b134`, `cde14045` |
| C13 | F2's WebKit failure (`page.reload: WebKit encountered an internal error`) was caught locally, not in CI; the fix turned off prefetch on the Calendar link and changed no test. | PR #44 description; commit `42eced3` on `simulation/claudex-f2` |
| C14 | No CI run failed on any feature PR. | `eval/raw/ci.json` (`failed_ci_runs` 0 for #43 to #46) |
| C15 | F4's PR conflicted with F3 after F3 merged; Codex resolved six files; a fresh ship run followed. | `decisions/SIMULATED.md` D30; commit `01c5398` on `simulation/claudex-f4`; ship run `cde14045` |
| C16 | F4's first Opus review approved; the review after the merge requested changes for an important finding: open sign-up let any new account write `media`. The address round fixed it with a test, and review 2 approved. | ship runs `d1916bc0` (approved) and `cde14045` (changes requested, then approved); commit `8116ea5` |
| C17 | Every review ruled on test files changed by fix or address rounds when there were any (F4: two files, both accepted). | ship run `cde14045` review-2 output; `harness/archon/templates/ship.yaml` |
| C18 | The machine restarted while the session was idle, killing running builds; F4's build was resumed twice with `archon workflow resume`. | `evidence/friction-log.md`; build run `f60f65a5` |
| C19 | The harness smoke test (F0) passed four paths and a resume, and found 7 harness bugs, fixed before Part B. | `evidence/f0-smoke.md`; PR #37 |
| C20 | CI and local gating run the same script, `harness/scripts/checks.sh`, including WebKit. | `.github/workflows/orchestrator-sim-claudex.yml`; `project/claudex.json` |
| C21 | The eval engine reads model, tokens, cost and timing per step from Archon's history, and CI runs through the GitHub REST API, with no hand-supplied data. | `harness/scripts/metrics.py`, `harness/scripts/ci-history.sh`; eval run in `eval/raw/` |
| C22 | Screenshots were taken after the features were built, on Chromium only, with throwaway users and sample data. | `evidence/screenshots/manifest-base.json` (app `8386916`), `manifest-f4.json` (app `c651534`); `scripts/screenshots/capture.cjs` |
| C23 | As user B, the F4 API refused A's todo: read, update and delete returned 404; a signed-out list returned 403; a client-supplied owner was ignored. | `evidence/screenshots/f4-api-check.json` |
| C24 | Spec folders are numbered per branch, so F4's first folder (`003`) collided with F3's; it was renumbered to `004`. | commit `32af99c` on `simulation/claudex-f4`; `evidence/friction-log.md` |
| C25 | The baseline's initial migration (Payload-generated in Part A) fails to roll back (`DROP TABLE media`). | `evidence/friction-log.md`; PR #44 description |
| C26 | The orchestrator wrote no product code, specs or reviews. It renamed one spec folder (D30) and appended decision rows. | Feature code commits come from Codex nodes in Archon build, fix and address runs (`eval/raw/history.json`) or the Codex conflict run (D30, commit `01c5398`); orchestrator commits touch only `harness/`, `decisions/`, `evidence/`, `briefs/`, `eval/` and the spec-folder rename `32af99c`. Git author names don't distinguish them (one container identity). |
| C27 | HARDEN (change 9) merged in PR #54. Live Archon checks at `cadc61e` found five gaps, fixed in `1995699`; self-tests went from 29 to 43, and the 14 added all fail on `cadc61e`. The draft-PR path was checked at node level only; the GitHub merge block wasn't tested. | PR #54 description and commits `1995699`, `86acb2b`; `harness/scripts/selftest.sh` |
| C28 | `master` has no branch protection and no rulesets (checked 2026-12-02), and the automation's GitHub identity is the owner's account. | GitHub REST API: `branches/master/protection` returned 404 "Branch not protected"; `rulesets` returned `[]`; `user` returned the owner's login |
