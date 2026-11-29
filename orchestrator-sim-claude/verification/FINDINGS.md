# Verifier findings

Scope: every claim in `SIMULATION-REPORT.md` (IDs C1–C47, plus one unnumbered factual claim marked X1), checked against `EVIDENCE.md` and the evidence it points to. Checked on 2026-11-29 from branch `claude/build-eval-engine-sim-ej65nh` at 7ff960c.

What I could check directly:
- Repo files, branches and commits.
- GitHub PRs, issues, labels, branches, CI runs and CI job logs, through the unauthenticated REST API, which worked from this container.
- Archon's own database (`sqlite3 /root/.archon/archon.db`).
- I re-ran `bun scripts/eval/history.ts`.
- I re-ran `gitleaks git --log-opts=--all`.

What I couldn't run (permission refused in this session): `archon validate workflows`, `unzip`, and `scripts/checks.sh` against `simulation/claude`, which would have needed a checkout or worktree.

Many evidence files (`evidence/preflight/*`, `evidence/friction-log.md`, `evidence/ci/*.txt`) are notes the author wrote, not raw tool output. Where a claim rests only on such a note, I say so.

## Summary

| Status | Count |
|---|---|
| Verified | 42 |
| Overstated | 2 |
| Contradicted | 0 |
| Unverified | 7 |
| **Total rows** | **51** |

C8, C41 and C42 are each split into a fact row (a) and an estimate or unsourced row (b).

The main problems:
1. **C32: the secret leak is bigger than reported.** The report names one CI run that printed `PAYLOAD_SECRET` in plain text. The job logs show three PR #4 runs did: 46220448595 (value starts `dfb5`), 46220494107 (`44bc`) and 46220496099 (`1730`). Those logs are still publicly downloadable.
2. **C2: the verifier claim is overstated.** "The verifier ran as a new headless `claude -p` session" had not happened when the report was written. Attempt 1 hit the usage limit with no output and 17 permission denials (`evidence/verifier-attempt1.json`). Also, PRs were opened, CI was watched and merges were done by the operator through Archon gates, not by Archon.
3. **C21: one of the two cited runs doesn't show WebKit.** The log for run 46242936835 shows only `e2e fail (129s)`, so it does not show that the failure was on `phone-webkit`.

## Claims

| Claim | Status | Evidence checked | Note |
|---|---|---|---|
| C1 F1–F3 merged via PRs #9/#10/#11; F4 PR #13 open, green CI, checklist, not merged | Verified | GitHub API: #9 merged 03:59:22Z, #10 04:32:58Z, #11 08:55:50Z, #13 open; run 46248355236 success; PR #13 body has the checklist; D25 | Issue #8 (F4) is also still open. |
| C2 MODE A; verifier ran as a new headless `claude -p` session | Overstated | `evidence/preflight/09-provider.txt` (PONG via Archon), `10-new-session.txt`, `evidence/verifier-attempt1.json`, `CHECKPOINT.md`, `.archon/workflows/bengine/ship.yaml` `pr`/`merge` gate nodes | MODE A is supported. The preflight only shows that a new session *can* start. The only recorded verifier run (attempt 1) failed: `is_error: true`, "You've hit your 5-hour limit", 17 permission denials, no findings. The report's "Verification" section is empty. Opening PRs, waiting for CI and merging were operator-answered gates, not Archon steps. |
| C3 Only F4 went issue→PR in one run with no failures; F1 and F2 each cancelled once by a workflow bug; F3 needed one CI-only fix round | Verified | `evidence/archon/runs/index.csv`; `eval/history.json`; run records | Literally true, but it leaves things out. F1 also had two earlier failed runs (eb22e1c0, 70d1be12; Archon `postCreate`). F3 also had a cancelled cifix launch, 2046e217, which the report's timeline omits. |
| C4 Flaky WebKit test and CI-log secret slipped past checks; reviewer caught neither | Verified | `evidence/ci/flaky-webkit.txt`; `evidence/ci/harness-pr4.txt`; grep of `evidence/review/*` for PAYLOAD_SECRET/flaky/WebKit (none relevant) | The harness PR #4, where the secret leaked, never went to the reviewer at all. The leak covers 3 runs, not 1 (see C32). |
| C5 Eval runs on Archon as bash/bun nodes reading Archon SQLite; workarounds for CI data and issues | Verified | `.archon/workflows/bengine/eval.yaml`; `scripts/eval/history.ts` (queries `remote_agent_workflow_events`); run c70e1eeb record | |
| C6 Usage limit stopped work 04:40:18 → 08:12:55 UTC | Verified | `sqlite3 archon.db`: `node_failed tasks 04:40:18`, `wait_started 04:40:18`, `workflow_unpaused 08:12:55` for c14a9d76; `evidence/archon/f3-usage-limit.txt` | EVIDENCE.md says these events are in `evidence/archon/runs/c14a9d76-….txt`. That file has no event timestamps; only the DB does. |
| C7 Claude Code, `claude`, `claude -p`, Archon provider `claude` | Verified | `provider: claude` in all four `bengine/*.yaml`; `PREFLIGHT.md`; `10-new-session.txt` | |
| C8a Spec Kit 1.4.6.dev0 installs `/speckit-<command>` hyphen skills; `--ai` removed; `bypassPermissions` refused | Verified | `evidence/preflight/07-speckit.txt` (author's notes); `.claude/skills/speckit-*` directories exist with hyphen names | The refusal and the `--ai` error are recorded only in the author's notes. |
| C8b "SETUP said `/speckit.<command>`"; ~3 min lost | Unverified | No SETUP document in the repo; `evidence/friction-log.md` says ~3 min | It's an estimate, and the SETUP text it refers to isn't available. |
| C9 `AGENTS.md` plus `CLAUDE.md` containing `@AGENTS.md` | Verified | Both files | |
| C10 Archon v0.17.1 4bc397d, source install with bun, release download 403, telemetry off | Verified | `evidence/preflight/08-archon.txt` | Author's notes; the 403 was not re-tested. |
| C11 specify-cli 1.4.6.dev0 via uv | Verified | `07-speckit.txt` | |
| C12 Preflight GO, MODE A; checks 1 and 5 passed only via substitute; strict reading = NO-GO | Verified | `PREFLIGHT.md` rows 1 and 5; `01-github.txt`; `05-playwright.txt`; run 46219771580 success; issue #1 exists (closed) | `01-github.txt` says "branch deleted: git push origin --delete preflight/test-branch". `PREFLIGHT.md` says the delete was refused, and the API shows the branch still exists (HTTP 200). The evidence file is wrong on that line. |
| C13 `simulation/claude` used because issue #3 shows a parallel Codex simulation | Verified | Issue #3 body (Codex preflight, base `simulation/codex`); D0 | |
| C14 Harness PR #4: CI green twice; merged 03:32 | Verified | PR #4 merged 03:32:52Z; runs 46220448595, 46220494107, 46220496099, 46220674571 all success | There were 4 green runs on PR #4, not 2. |
| C15 F1 runs eb22e1c0, 70d1be12 failed in ~6 s on postCreate | Verified | `index.csv` (6 s each); `evidence/archon/f1-attempt1/2-*.txt` ("Setup process group termination failed") | "~2 min" lost is an estimate, and matches the friction log. |
| C16 F1 run 1e299a9e durations; implement 1 iteration; checks failed in 21 ms on missing mkdir | Verified | Run record: specify 49.9s, clarify-ask 19.8s, plan 1m37s, tasks 1m42s, implement 10m57s, checks ✗ 21ms "No such file or directory"; `history.json` implementIterations 1 | |
| C17 F1 ship b63f4cf5: checks 22.9s, review 52.5s changes, address 1m41s, recheck, review-2 41.6s approve; PR #9 merged | Verified | Run record; `f1-review.json.txt` (changes_requested), `f1-review-2.json.txt` (approve); run 46222576791 success | |
| C18 F2 run 2c1c1235 durations; review 39.4s approved; cancelled by namespaced-id verdict bug | Verified | Run record: specify 1m14s, plan 2m40s, tasks 1m58s, implement 17m23s, ship__checks 41.7s, ship__review 39.4s approve, ship__verdict `"from":"none (review did not run)"`; commit 958460f | |
| C19 F2 ship 47c9c76c: checks 40.5s, review 43.5s approve; PR #10 merged | Verified | Run record; `f2-review.json.txt`; PR #10 merged | |
| C20 F3 run c14a9d76: specify 1m9s, plan 4m22s; pause at tasks 04:40:18; resume 08:12:55; tasks 2m13s, implement 12m27s, checks 1m18s, review 49.7s approve; PR #11 opened | Verified | Run record; archon.db events (see C6) | |
| C21 F3 CI runs 46242936835 and 46243633078 failed on `phone-webkit` | Overstated | Job logs: 141285771510 (run 46243633078) shows `[phone-webkit] calendar.spec.ts:306`, 1 failed / 239 passed; 141283603755 (run 46242936835) shows only `e2e fail (129s)` | Both runs failed. Only the second log shows the failure was in `phone-webkit`. For the first, the project is inferred. |
| C22 Fix round e70cc8cf: ci-fix 4m6s, checks 1m12s; run 46244414747 green | Verified | Run record; GitHub run 46244414747 success (head 147beac) | |
| C23 F3 re-review 223590aa 36.8s approved; PR #11 merged | Verified | Run record (review 36.8s approve, merge "Merged PR #11 as 47a1ba0"); PR #11 merged 08:55:50Z | |
| C24 F4 c5ed186e: specify 1m33s, 5 clarify Qs, plan 4m38s, tasks 3m4s (50), implement 25m44s (1 iter), checks 2m43s, review 1m13s approve; CI 46248355236 green; not merged | Verified | Run record; `specs/004-user-auth/tasks.md` on `origin/claude/f4-auth` has 50 `T###` task lines; `history.json`; run 46248355236 success; D19–D23 | |
| C25 Eval runs 11c9a0ff, c804d46c (superseded), c70e1eeb; final setup 30.2s, journeys 59.1s, Lighthouse 1m2s; issue #15 | Verified | Run records; `run-ids.txt`; issue #15 exists; `eval/` on this branch matches commit 7524a52 (empty diff) | |
| C26 Build-engine agent cost $25.29 | Verified | Re-ran `bun scripts/eval/history.ts`; output identical to `eval/history.json` except `generatedAt`; costUsd sum = 5.13+5.74+6.63+7.79 = 25.29 | |
| C27 D0–D25 = 26 rows: 14 clarify, 4 spec approvals, 4 merges, 2 fix-round calls, branch + harness | Verified | `decisions/SIMULATED.md`: clarify D2–4, D7–9, D12–14, D19–23 (14); approvals D5, D10, D15, D24; merges D6, D11, D18, D25; D16–D17; D0–D1 | Some gate answers have no row: the F3 `ship__merge` reject in c14a9d76, the eval `open-issue` gate, every `pr` gate, and the merges of harness PRs #12 and #14. |
| C28 `COOKIE_SECURE=0` disables Secure even in production (Users.ts) | Verified | `origin/claude/f4-auth:todo-cal/src/collections/Users.ts` lines 19–23: `secure: process.env.NODE_ENV === 'production' && process.env.COOKIE_SECURE !== '0'` | |
| C29 Local checks passed in round 0 for every feature; engine fix loop never ran; only fix round was e70cc8cf | Verified | `history.json` checkRuns (all ok) and fixRounds (only e70cc8cf = 1); `fix` nodes skipped in every run record | |
| C30 WebKit blocked locally; F3 day links broke an F2 test on WebKit via cancelled prefetches; CI caught it | Verified | `05-playwright.txt`; `f3-cifix1-builder.txt`; commit 147beac; run 46243633078 log ("due to access control checks") | The cause is the builder's diagnosis. It is backed by the `prefetch={false}` fix turning CI green. |
| C31 Same F2 test passed in 46224921621, failed in 46243273806, passed in 46243310743 | Verified | GitHub runs: success / failure / success; job log 141284647287: `✘ [phone-webkit] calendar.spec.ts:279 … AC4: invalid month params`, 1 failed / 185 passed; 9879524 changed only `scripts/checks.sh` and evidence files | Line 279 before F3 and line 306 after are the same test title. |
| C32 `PAYLOAD_SECRET` in plain text in run 46220496099; gitleaks doesn't scan logs; masked in next commit | Verified | Job log 141213838654: `PAYLOAD_SECRET: 1730…` (×2); commit ffa923e (ci.yml `::add-mask::`); job log 141220384633 (run 46222576791): `PAYLOAD_SECRET: ***` | True as written, but incomplete. Runs 46220448595 (job 141213693604, `dfb5…`) and 46220494107 (job 141213833463, `44bc…`) also printed a secret in clear. The old logs were not deleted and are still public. |
| C33 CI failure opaque before PR #12; artifact download 403; checks.sh now prints failing logs | Verified | Job log for 46242936835 has only the summary line; commit 9879524 adds 10 lines to `scripts/checks.sh`; 46243273806 log prints the failing test | The 403 is recorded only in the author's note `f3-pr11-run1.txt`. |
| C34 No issue labelled `blocked` | Verified | GitHub labels list: no `blocked` label exists; issues #5–#8 have only sim:claude/feature/tier:* | |
| C35 Reviewer fresh, Read/Glob/Grep only; boundary is a prompt instruction | Verified | `ship.yaml` lines 74–75, 104, 140–141, 151 (`context: fresh`, `allowed_tools: [Read, Glob, Grep]`, "Do not read any other path") | |
| C36 What reviewers caught (F1, F2 ×2 overrideAccess, F4 three minors in checklist) | Verified | `f1-review.json.txt`, `f1-address.json.txt`, `f2-review-run1.json.txt`, `f2-review.json.txt`, `f4-review.json.txt`; F4 tasks T029/T033/T044; PR #13 body | F1's open-access finding was deferred to F4 (FR-009), not changed. |
| C37 F1 major finding was a false positive from migration JSON excluded from the diff; no review caught the WebKit issues; re-review silent on the fix-round test edit | Verified | Commit 5d4b148 removes `':(exclude)todo-cal/src/migrations/*.json'`; commit ed7bcdb contains `20261129_034046_todos.json`; `f3-rereview.json.txt` has no mention of "announcer", "prefetch" or 147beac; 147beac diff edits `layout.spec.ts` | The re-review's "An F2 test was edited" finding refers to the earlier `calendar.spec.ts` edit from implement, not the fix round. |
| C38 Usage limit cost 3h32m; no CHECKPOINT written at the time | Verified | archon.db events (C6); `git log -- CHECKPOINT.md`: first commit 59e86d8 at 08:15:37 | |
| C39 F3 CI-only failure took 18.5 min (08:33:53 → 08:52:20) | Verified | GitHub `updated_at`: 46242936835 08:33:53Z, 46244414747 08:52:20Z (18m27s) | |
| C40 create-payload-app TTY failure, 600 s hang, main template failed, tag worked; ~13 min | Verified | `04-payload-scratch.txt`; `friction-log.md` (03:04–03:17) | Labelled as an estimate; the source is the author's notes. |
| C41a Workflow bugs and measured costs: F1 ship 4.1 active min, F2 ship 1.4, false-positive round 2.8 min | Verified | `history.json`: b63f4cf5 activeSeconds 245, 47c9c76c 87; b63f4cf5 record 1m41s + 23.9s + 41.6s = 166.5 s; commits 5821b9e, 958460f, 5d4b148 | |
| C41b "~10 min of my fixes" | Unverified | `friction-log.md` gives ~6 min for the mkdir fix only; no figure for the other two | Estimate with no source. |
| C42a `--workflow-source` covers only `.archon/`; eval run c804d46c superseded (stale scripts); definitions from `origin/<base>` by default | Verified | `eb22e1c0` record "Definitions: origin/simulation/claude at e8a02b82261b"; `run-ids.txt`; friction log | The limitation of `--workflow-source` is recorded only in the friction log. |
| C42b ~5 min lost | Unverified | No figure in the friction log | Estimate with no source. |
| C43 Archon ignores `skills:` on loop nodes; implement reads SKILL.md by path; <1 min | Unverified | `build.yaml` lines 136–137 do read SKILL.md by path; friction log mentions a "validate warning", but its output isn't recorded | I couldn't re-run `archon validate workflows` (permission refused). The workaround is verified; the Archon behaviour isn't. |
| C44 Eval: 160 Playwright tests (desktop + phone) and Lighthouse via bash nodes; bun reads archon.db; writes SCORECARD | Verified | `eval/e2e.json` stats expected 160, unexpected 0, flaky 0, projects desktop and phone; 4 Lighthouse JSONs; `eval.yaml`; `history.ts` re-run | The eval ran on `simulation/claude` @ 2499bf1, without F4. |
| C45 Workarounds: ci-runs.json, issue gate, cifix modelling, `ship__` stripping | Verified | `eval/ci-runs.json`; `eval.yaml` `open-issue` gate; `cifix.yaml`; `history.ts` lines 37/39 `replace(/^ship__/` | The list leaves out that the build engine's PR open, CI wait and merge are operator gates too (`ship.yaml` `pr`/`merge`). |
| C46 What Archon can't do without changes | Unverified | Labelled judgement; Archon's forge plugin was untested | Supporting items C15, C42a are verified; C43 is not. |
| C47 Phone vs proper screen | Unverified | Labelled judgement | The facts it cites (50 F4 tasks, PR #13 checklist) are verified. |
| X1 (Top-5 #5) "CHECKPOINT.md is updated after every gate (done from 08:20 onwards)" | Unverified | `git log -- CHECKPOINT.md`: commits at 08:15:37, 09:07:37, 09:54:10, 11:54:56 only | Gates were answered at about 08:46, 08:57, 09:01, 09:08 and 09:44. Git does not show a checkpoint after each; any uncommitted updates can't be checked. |

## Omissions

Things the repo or GitHub show that the report leaves out or understates:

1. **The secret leaked in three CI runs, not one, and the logs are still public.** Runs 46220448595, 46220494107 and 46220496099 (all PR #4) each print a different random `PAYLOAD_SECRET` in clear text in the job log env dump. I confirmed this through the public job-log API. They were throwaway CI secrets, but the logs were not deleted. `gitleaks git --log-opts=--all` over 133 commits found no leaks in git, and no `.env` or `*.db` file has ever been committed; only `todo-cal/.env.example` is tracked, with an empty secret.
2. **Verification was not done when the report was written.** The "Verification" and "Author's response" sections are placeholders. Verifier attempt 1 failed on the usage limit with 17 permission denials (`CHECKPOINT.md`, `evidence/verifier-attempt1.json`).
3. **PR, CI and merge steps ran outside Archon.** The `pr` and `merge` nodes in `ship.yaml` are operator-answered gates. The operator opened every PR, waited for CI and merged, using GitHub MCP. The report presents the build engine as Archon-run (C2) and lists only the eval issue gate as a workaround (C45).
4. **Harness changes were merged into the base mid-run.** PR #12 was merged at 08:39:05Z, between F3's two CI runs, and was merged into the F3 branch as 22408da. PR #14 was merged at 09:50:29Z, 5 s before the final eval run c70e1eeb started. Neither has a row in `decisions/SIMULATED.md`, and the report never mentions PR #14.
5. **Some gate answers have no decision row.** These are the F3 `ship__merge` "reject" (c14a9d76), every `pr` gate answer, and the eval `open-issue` gate.
6. **There was a cancelled cifix launch.** Run 2046e217 (bengine-cifix, cancelled after 3 s: "build run still active on path") is missing from the report's timeline. `index.csv`, `run-ids.txt` and the scorecard list it.
7. **The eval left F4 out.** The 160 Playwright tests and the Lighthouse scores are for `simulation/claude` @ 2499bf1 (F1–F3). F4's auth tests and pages are not in the eval. Issue #15 says so; the report's eval section does not. The two eval runs are labelled "final eval after F1-F4" in Archon (`index.csv`), but they didn't include F4.
8. **Items still open.** PR #13 is open. Issue #8 (F4) and issue #15 (scorecard) are open. Issue #3, "Preflight: NO-GO" from the parallel Codex simulation, is open.
9. **Preflight leftovers are still there.** The `preflight-test` label and the `preflight/test-branch` branch still exist (`PREFLIGHT.md` discloses this). `evidence/preflight/01-github.txt` wrongly says the branch was deleted.
10. **Some EVIDENCE.md pointers are wrong.** The C6 and C38 rows cite the exported run record `evidence/archon/runs/c14a9d76-….txt` for the 04:40:18 and 08:12:55 events. That file holds no event timestamps; the values exist only in `~/.archon/archon.db`. Commit 9879524 also added empty `evidence/review/f3-address.json.txt` and `f3-review-2.json.txt`.
11. **Not re-run here.** I didn't run `scripts/checks.sh` against the integrated base. The latest push CI on `simulation/claude` (run 46249370095, 2499bf1) passed, and so did F4's PR CI (run 46248355236). The F4 CI log shows only `e2e pass (261s)`, so it doesn't show by name that the `phone-webkit` project ran.
12. **A file was already modified when I started.** `evidence/verifier-prompt-check.txt` had an unstaged change before I began (a line about "Verifier attempt 2 … 11:56:18Z"). Per the instructions, I didn't commit or edit it. `verification/VERIFIER_PROMPT.md` matches the task prompt I was given.
