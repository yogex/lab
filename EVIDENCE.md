# Evidence ledger

One row per claim ID in `SIMULATION-REPORT.md`. Paths are relative to the repo root on branch `claude/build-eval-engine-sim-ej65nh` (also merged into `simulation/claude`).

Archon run records are exported to `evidence/archon/runs/<run-id>.txt`, one file per run, holding `archon workflow get <id> --verbose` output. `evidence/archon/runs/index.csv` lists every run. Per-run metrics come from Archon's SQLite history (`remote_agent_workflow_events`) and are rendered in `eval/history.json` and `eval/SCORECARD.md`, which are produced by the final eval run. `evidence/runs/run-ids.txt` maps each feature to its run IDs.

To re-run checks: `scripts/checks.sh` from the repo root (needs pnpm, gitleaks and the Playwright Chromium build). To recompute metrics: `bun scripts/eval/history.ts`. This only works on the machine holding `~/.archon/archon.db`; elsewhere, use the exported files.

| Claim | Statement (short) | Evidence |
|---|---|---|
| C1 | F1–F3 merged (PRs #9, #10, #11); F4 PR #13 open, green CI, not merged | PRs #9 (merged 03:59:22Z), #10 (04:32:58Z), #11 (08:55:50Z), #13 (open); CI run 46248355236; `decisions/SIMULATED.md` D25 |
| C2 | MODE A; PR/CI/merge done by the operator; verifier as a new `claude -p` session (attempt 2) | `PREFLIGHT.md`; `evidence/preflight/09-provider.txt`; `evidence/preflight/10-new-session.txt`; `evidence/verifier-attempt1.json`; `evidence/verifier-attempt2.json`; commit 90d64b0; `.archon/workflows/bengine/ship.yaml` (`pr`, `merge` gates) |
| C3 | Only F4 went issue → PR in one run with no failures | `evidence/archon/runs/index.csv` (statuses per run); `evidence/runs/run-ids.txt`; runs eb22e1c0, 70d1be12 (failed), 1e299a9e, 2c1c1235 (cancelled), e70cc8cf (cifix, F3), c5ed186e (F4, completed) |
| C4 | A flaky WebKit test and a CI-log secret slipped past checks; the reviewer caught neither | `evidence/ci/flaky-webkit.txt`; `evidence/ci/harness-pr4.txt`; reviewer outputs in `evidence/review/` (no mention of either) |
| C5 | Eval runs on Archon as bash/bun nodes reading its SQLite; workarounds for CI and issue | `.archon/workflows/bengine/eval.yaml`; `scripts/eval/history.ts`; `scripts/eval/scorecard.ts`; `eval/ci-runs.json`; final eval run record in `evidence/archon/runs/` |
| C6 | Usage limit 04:40:18 → 08:12:55 | `evidence/archon/f3-usage-limit.txt`; `evidence/archon/f3-c14a9d76-events.csv` (node_failed tasks 04:40:18; workflow_unpaused 08:12:55), exported from `remote_agent_workflow_events` |
| C7 | SETUP values used | `PREFLIGHT.md`; `.archon/workflows/bengine/build.yaml` (`provider: claude`); `evidence/preflight/10-new-session.txt` |
| C8 | Spec Kit 1.4.6.dev0 names skills `/speckit-<command>`; `--ai` removed; bypassPermissions refused | `evidence/preflight/07-speckit.txt`; `.claude/skills/speckit-*/SKILL.md` |
| C9 | AGENTS.md + CLAUDE.md importing it | `AGENTS.md`; `CLAUDE.md` (content `@AGENTS.md`) |
| C10 | Archon v0.17.1 4bc397d, source install, release blocked, telemetry off | `evidence/preflight/08-archon.txt` |
| C11 | Spec Kit 1.4.6.dev0 via uv | `evidence/preflight/07-speckit.txt` |
| C12 | Preflight GO; two checks passed only through a substitute | `PREFLIGHT.md` rows 1 and 5; `evidence/preflight/01-github.txt`; `evidence/preflight/05-playwright.txt`; CI run 46219771580 |
| C13 | `simulation/claude` used because of a parallel Codex simulation | issue #3; `decisions/SIMULATED.md` D0 |
| C14 | Harness PR #4 green twice, merged 03:32 | PR #4 (merged 2026-11-29T03:32:52Z); CI runs 46220496099, 46220674571 |
| C15 | F1 runs eb22e1c0 and 70d1be12 failed in ~6 s on postCreate | `evidence/archon/f1-attempt1-eb22e1c0.txt`; `evidence/archon/f1-attempt2-70d1be12.txt`; `evidence/archon/runs/index.csv` (03:33:03→03:33:09, 03:33:28→03:33:34) |
| C16 | F1 run 1e299a9e step durations; checks failed in 21 ms on a missing mkdir | `evidence/archon/f1-attempt3-1e299a9e.txt`; `evidence/archon/runs/1e299a9e-b763-4115-9414-f9c4e0385dbd.txt` |
| C17 | F1 ship run b63f4cf5: checks 22.9 s, review changes, address 1m41s, review-2 approve; PR #9 merged | `evidence/archon/runs/b63f4cf5-7337-4eff-a92c-1d38cc10b8a0.txt`; `evidence/review/f1-review.json.txt`; `evidence/review/f1-address.json.txt`; `evidence/review/f1-review-2.json.txt`; `evidence/ci/f1-pr9.txt` (CI run 46222576791) |
| C18 | F2 run 2c1c1235 durations; review approved; cancelled by the namespacing bug | `evidence/archon/f2-build-2c1c1235.txt`; `evidence/archon/runs/2c1c1235-05e6-464f-864d-fbd30bd6e957.txt`; `evidence/review/f2-review-run1.json.txt` |
| C19 | F2 ship run 47c9c76c: checks 40.5 s, review 43.5 s approved; PR #10 merged | `evidence/archon/runs/47c9c76c-d039-4919-a515-c0422134b6e6.txt`; `evidence/review/f2-review.json.txt`; `evidence/ci/f2-pr10.txt` (CI run 46224921621) |
| C20 | F3 run c14a9d76 durations, pause at tasks, resume | `evidence/archon/runs/c14a9d76-5224-4598-902f-7888144b29af.txt`; `evidence/archon/f3-usage-limit.txt`; `evidence/review/f3-review.json.txt` |
| C21 | F3 CI runs 46242936835, 46243633078 failed; only 46243633078's log names phone-webkit | `evidence/ci/f3-pr11-run1.txt`; CI runs 46242936835, 46243633078 (job log shows `[phone-webkit] calendar.spec.ts:306`) |
| C22 | Refused cifix launch 2046e217; fix round 1 e70cc8cf: ci-fix 4m6s, checks 1m12s; CI 46244414747 green | `evidence/archon/runs/2046e217-2b7e-4016-8996-2cb7c95b036a.txt`; `evidence/archon/runs/e70cc8cf-af35-48ba-9853-bc0331458c69.txt`; `evidence/review/f3-cifix1-builder.txt`; `evidence/runs/f3-cifix1.txt`; CI run 46244414747 |
| C23 | F3 re-review 223590aa 36.8 s approved; PR #11 merged | `evidence/archon/runs/223590aa-f532-4bd2-b7bd-2540def8c206.txt`; `evidence/review/f3-rereview.json.txt`; PR #11 |
| C24 | F4 run c5ed186e durations, 50 tasks, 5 clarify questions, review approved, CI green, not merged | `evidence/archon/runs/c5ed186e-7d3c-4527-bb9c-1e0d098009d3.txt`; `specs/004-user-auth/tasks.md` on branch `claude/f4-auth`; `evidence/review/f4-review.json.txt`; `evidence/ci/f4-pr13.txt`; CI run 46248355236; PR #13 |
| C25 | Eval runs: trial 11c9a0ff, superseded c804d46c, final c70e1eeb; scorecard issue #15 | `evidence/runs/run-ids.txt`; `evidence/archon/runs/`; `eval/SCORECARD.md` (generated by run c70e1eeb); issue #15; `evidence/archon/runs/c70e1eeb-16fb-406b-b83b-f8ae51514b97.txt` |
| C26 | Build-engine agent cost $25.29 (Archon-recorded) | `eval/history.json` (sum of `costUsd` over bengine-build/ship/cifix runs); `eval/SCORECARD.md` totals table |
| C27 | 26 decision rows D0–D25; 14 clarify answers; F4 had 5 questions | `decisions/SIMULATED.md`; `evidence/archon/runs/c5ed186e-7d3c-4527-bb9c-1e0d098009d3.txt` (clarify-ask output) |
| C28 | `COOKIE_SECURE=0` disables Secure even in production | `todo-cal/src/collections/Users.ts` lines 19–23 on branch `claude/f4-auth` (PR #13) |
| C29 | Local checks passed in round 0 for every feature; only fix round was e70cc8cf | `eval/history.json` (`checkRuns`, `fixRounds` per run); `evidence/ci/f3-local-round0-checks.json` |
| C30 | WebKit blocked locally; F3 day links broke an F2 test on WebKit via cancelled prefetch requests | `evidence/preflight/05-playwright.txt`; `evidence/review/f3-cifix1-builder.txt`; CI run 46243633078 log; commit 147beac |
| C31 | Same F2 test passed in 46224921621, failed in 46243273806, passed in 46243310743 | `evidence/ci/flaky-webkit.txt`; those three CI runs |
| C32 | PAYLOAD_SECRET printed in CI runs 46220448595, 46220494107, 46220496099; masked in ffa923e | `verification/FINDINGS.md` omission 1; `evidence/ci/harness-pr4.txt`; job logs of those three runs (env dump of the upload-artifact step); commit ffa923e; CI run 46222576791 log shows `PAYLOAD_SECRET: ***` |
| C33 | CI failure opaque before PR #12; artifact download 403; checks.sh now prints failing logs | `evidence/ci/f3-pr11-run1.txt`; commit 9879524 (`scripts/checks.sh`); CI run 46243273806 log (prints the e2e log group) |
| C34 | No issue labelled blocked | issues #5–#8 labels (sim:claude, feature, tier:*); `decisions/SIMULATED.md` (no "blocked" decision) |
| C35 | Reviewer limited to Read/Glob/Grep; boundary is a prompt instruction | `.archon/workflows/bengine/ship.yaml` (`review` node: `allowed_tools: [Read, Glob, Grep]`, prompt "Do not read any other path") |
| C36 | What reviewers caught (F1 test weaknesses and afterError; F2 overrideAccess ×2; F4 owner validate, email normalisation, CSRF) | `evidence/review/f1-review.json.txt`; `evidence/review/f2-review.json.txt`; `evidence/review/f2-review-run1.json.txt`; `evidence/review/f4-review.json.txt`; `specs/004-user-auth/tasks.md` T029/T033/T044 (branch `claude/f4-auth`) |
| C37 | F1 major finding was a false positive caused by the diff excluding migration JSON; no review caught the WebKit problems; the re-review skipped the fix-round test edit | `evidence/review/f1-review.json.txt`; `evidence/review/f1-address.json.txt` (T027: "already committed in ed7bcdb"); commit 5d4b148; `evidence/review/f3-rereview.json.txt` (no mention of `layout.spec.ts` announcer change); `evidence/review/f3-cifix1-builder.txt` |
| C38 | Usage limit cost 3h32m; no CHECKPOINT written at the time | `evidence/archon/f3-usage-limit.txt`; Archon events 04:40:18 node_failed, 08:12:55 workflow_unpaused (`evidence/archon/f3-c14a9d76-events.csv`); git log shows CHECKPOINT.md first committed after 08:12 |
| C39 | F3 CI-only failure took 18.5 min (08:33:53 → 08:52:20) | CI run 46242936835 (updated_at 08:33:53Z), CI run 46244414747 (updated_at 08:52:20Z) |
| C40 | create-payload-app TTY failure and 600 s hang; main-branch template failed; tagged template worked (~13 min estimate) | `evidence/preflight/04-payload-scratch.txt`; `evidence/friction-log.md` |
| C41 | Workflow bugs and their measured re-run costs | `evidence/friction-log.md`; `eval/history.json` (`activeSeconds` for b63f4cf5 and 47c9c76c); `evidence/archon/runs/b63f4cf5-7337-4eff-a92c-1d38cc10b8a0.txt` (address 1m41s, recheck 23.9s, review-2 41.6s); commits 5821b9e, 958460f, 5d4b148 |
| C42 | `--workflow-source` covers only `.archon/`; one eval run superseded; definitions come from origin/<base> by default | `evidence/friction-log.md`; `evidence/archon/runs/eb22e1c0-030a-4357-83cc-d5bbd6889140.txt` ("Definitions: origin/simulation/claude"); eval run c804d46c record; `evidence/runs/run-ids.txt` |
| C43 | `skills:` ignored on loop nodes | `archon validate workflows` warning recorded in `evidence/friction-log.md`; `.archon/workflows/bengine/build.yaml` implement prompt reads `.claude/skills/speckit-implement/SKILL.md` |
| C44 | Eval: 160 Playwright tests and Lighthouse via bash nodes; metrics from SQLite events | `eval/SCORECARD.md`; `eval/e2e.json`; `eval/lighthouse/*.json`; `scripts/eval/history.ts` |
| C45 | Workarounds: ci-runs.json, issue gate, cifix modelling, namespace stripping | `eval/ci-runs.json`; `.archon/workflows/bengine/eval.yaml` (`open-issue` gate); `.archon/workflows/bengine/cifix.yaml`; `scripts/eval/history.ts` (`replace(/^ship__/`) |
| C46 | What Archon can't do without changes (judgement; forge path untested) | judgement; supported by C42, C43, C15 and `evidence/preflight/01-github.txt` (gh unauthenticated) |
| C47 | Phone vs screen | judgement; F4 task count 50 (`specs/004-user-auth/tasks.md`); PR #13 checklist |
| C48 | Verifier counts and corrections | `verification/FINDINGS.md` (commit 90d64b0); `evidence/verifier-attempt2.json` |
| C49 | Screenshots taken ~14:18 UTC on 2026-11-29 after the run, by a script, with seeded data, Chromium only; added after verification | `evidence/screenshots/README.md`; `scripts/screenshots/capture.cjs`; `evidence/screenshots/manifest-base.json`, `manifest-f4.json` (file sizes and sha256) |
| C50 | F1/F2 list screenshots: add form, due dates, completed todo struck through (desktop, phone) | `evidence/screenshots/f1-list-desktop.png`, `f1-list-phone.png`; app commit 7524a52 (`git diff 2499bf1 7524a52 -- todo-cal` is empty) |
| C51 | F2 calendar: December 2026, Monday first, todos on 1st, 3rd, 15th | `evidence/screenshots/f2-calendar-desktop.png` |
| C52 | F3 phone calendar: counts per day; day panel for 1 December lists "Pay rent", `?day=` in the URL | `evidence/screenshots/f2-calendar-phone.png`, `f3-calendar-phone-day-panel.png`; the capture script's URL `/calendar?month=2026-12&day=2026-12-01` |
| C53 | F4 signed-out visit ends on the sign-in page | `evidence/screenshots/f4-signed-out-redirect-to-sign-in-desktop.png`, `...-phone.png`; app commit a31648e (PR #13 head) |
| C54 | F4 user A sees own 3 todos; user B sees none | `evidence/screenshots/f4-user-a-sees-own-todos-desktop.png`, `f4-user-b-sees-none-of-as-todos-desktop.png`, `f4-user-b-sees-none-phone.png` |
| C55 | F4 REST results: B list 0 docs, GET 404, PATCH 403, DELETE 403, POST owner ignored (stored owner 2 = B), signed-out 403, A's todo intact | `evidence/screenshots/f4-api-check.json` |
| C56 | Impact definition (three questions, rate up when unsure); written after the run, not used during it | `SIMULATION-REPORT.md` "Decision impact"; `decisions/IMPACT.md` (rules); judgement |
| C57 | 29 rows rated: 7 High, 16 Medium, 6 Low; all 7 High are F4 rows; D25 set by rule | `decisions/IMPACT.md`; `decisions/SIMULATED.md` D0 to D28 |
| C58 | My ad hoc list (D21, D20, D17, D0) missed D19, D22, D23; D17 and D0 rate Medium | `decisions/IMPACT.md`; the earlier list in `SIMULATION-REPORT.md` "Simulated decisions and approvals" |
| C59 | Proposed rule by impact; clarify and spec-approval gate waits of 10.4 to 21.1 s were my answers, not human response time | judgement; gate durations in `evidence/archon/runs/1e299a9e-*.txt`, `2c1c1235-*.txt`, `c14a9d76-*.txt`, `c5ed186e-*.txt` (clarify-answer 20.1, 19.2, 11.5, 19.9 s; spec-approval 21.1, 15.4, 10.4, 20.1 s) |
