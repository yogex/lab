# Checkpoint

- 2026-11-29 UTC, fresh G1 launch. Remote baseline `301078a4d678673fb82f3ae6ea74dd39b9eef241` matched; brief and Claude reference read from `99ed0f2a5edc9867b9b210d3e6fdf2dd57e5360e`.
- Integration branch `simulation/codex`. Master merge `ecded0a1677d4d3e412507c7aaad2506652f32b8`. Verifier lock pushed and verified in a fresh checkout at `16ac6745a9da0d5d5ca89b21a146d1c1652d02d8`.
- Required headless smoke failed twice. G1 GO is blocked. Additional G1 diagnostic probes in progress. G2 dispatch is gated on a strict GO.
- No feature issue, PR, Archon run ID or decision yet. Disposable GitHub probe prefix `codex-g1-16ac6745`.
- Resume preflight after restoring fresh Cloud Codex authentication with `timeout -k 5s 90s codex exec --json --sandbox read-only 'Reply with exactly CODEX_SMOKE_OK. Do not use tools.' </dev/null`. Recheck the remote and preserve the lock.

- Archon Bash passed repository access from the scratch folder project. The isolated echo-only gate is paused at run `297a5d16-d6f1-4691-beb4-3fc76a17a972`. Next action is approving that disposable echo gate before the actual provider probe. NO-GO remains in force. Reporting issue [#24](https://github.com/yogex/lab/issues/24).
- Echo-only gate completed on run `297a5d16-d6f1-4691-beb4-3fc76a17a972` and printed `after-gate-approved`. Authenticated repository access was reported in Bash run `11c046b2-6b30-4d3c-b8ea-e5ff01665e11`. Doctor passed after setting the native Codex binary path. Next diagnostic is the actual Codex provider prompt in the same scratch checkout.
- Archon's live Codex provider failed authentication in run `a77e8a34-a090-462f-a4e1-d89d3e843369`. Standalone session `01a228b1-bf0f-71b3-a3e5-ea225fa32f74` failed with the same error. Mode A and verifier startup remain blocked.
- Disposable GitHub branch creation stopped after two failures. The independent label and issue endpoints are next. Actions dispatch requires the disposable branch.

## G1 stopped at 2026-11-29T19:08:50Z

- Integration branch `simulation/codex`. Preflight parent and last confirmed remote head `16ac6745a9da0d5d5ca89b21a146d1c1652d02d8`; this checkpoint is in its preflight child commit.
- Decision **NO-GO**. No execution mode qualified and no feature issue, PR, decision or evaluation was dispatched. F4 never reached a gate. The echo-only diagnostic approval had no feature effect.
- Disposable label `codex-g1-16ac6745` and issue #25 deleted with API verification. The connector lookup found no matching probe branch after both creation attempts failed. No workflow was dispatched. Reporting issue [#24](https://github.com/yogex/lab/issues/24) remains open.
- The generated app, browser downloads, native libraries staged for WebKit, Archon and Spec Kit scratch paths, fresh and local scratch clones, SQLite files and raw probe logs were removed with the run's scratch directory. The production server was stopped by the probe's exit trap. The repo keeps only trimmed evidence. The scanner-backed worktree and history checks are still outstanding.

## Resume strict G1

Restore Cloud Codex authentication without overwriting the verifier lock. Use the existing branch and reporting issue. Fetch and inspect both refs before proceeding.

```bash
timeout -k 5s 55s git fetch origin master:refs/remotes/origin/master simulation/codex:refs/remotes/origin/simulation/codex
git log -4 --format='%H %P %s' origin/simulation/codex
git switch simulation/codex
git merge-base --is-ancestor 16ac6745a9da0d5d5ca89b21a146d1c1652d02d8 origin/simulation/codex
git diff --exit-code 16ac6745a9da0d5d5ca89b21a146d1c1652d02d8 origin/simulation/codex -- orchestrator-sim-codex/verification/VERIFIER_PROMPT.md
printf '%s  %s\n' 073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa orchestrator-sim-codex/verification/VERIFIER_PROMPT.md | sha256sum --check
timeout -k 5s 90s codex exec --json --sandbox read-only 'Reply with exactly CODEX_SMOKE_OK. Do not use tools.' </dev/null
```

Run the complete G1 matrix in [PREFLIGHT.md](PREFLIGHT.md) with fresh disposable resources after the smoke succeeds. Reopen feature dispatch only after Mode A, a fresh standalone verifier and all other required live checks pass. If the remote moved beyond this checkpoint, inspect whether the new commits clearly belong to this run before resuming.

## Updated brief rerun

- Same-run predecessor `aba4368603bc301b1f783e99bfc5e37bb85877a3`. Updated master `ea83947350278b3149e28dad0926c05607d6d8c4` merged on `simulation/codex`.
- The updated G1 authorizes named substitutes, including Mode B and verifier pending. Revalidate G1 and record substitutes before any feature work. Verifier lock still matches the original commit and digest.
- No feature work or high-impact decision yet. Previous preflight report issue is #24.
- Disposable branch `codex-g1-rerun-7e34a27` created. CI head `5b1d9ae97cd5f409f9e2b71b7cfff774d67b3f8e` is running at [Actions 46309292767](https://github.com/yogex/lab/actions/runs/46309292767). Disposable label and issue #27 deletion verified.
- Archon Doctor and GitHub Bash succeeded. Echo-only gate is paused in run `7a289787-78bb-4441-9ba8-0614261fb101`. Resume this disposable gate with `archon workflow approve 7a289787-78bb-4441-9ba8-0614261fb101 'Disposable echo probe only'` from the scratch checkout with the same `ARCHON_HOME`. Then run the actual provider probe.
- Updated G1 **GO (Mode B)**. Disposable CI succeeded on the exact probe head and enabled WebKit in CI. Branch, issue, label and Actions deletions verified. Provider failure was authentication only. Standalone verification remains pending, with a fresh subagent readiness check completed.
- Bash `6fe26c2b-dc1f-4789-b89d-ba49fc5aab76`, echo gate `7a289787-78bb-4441-9ba8-0614261fb101` completed. Provider run `c8a69d70-891a-43bc-9b85-19fd55f2ec7e` failed authentication. No feature issues or PRs yet.
- Next G2 gate: implement and dry-run the build, ship, CI-fix and eval harness before starting F1. Inspect the current integration head with `git log -3 --oneline` and begin from the committed GO recorded in `orchestrator-sim-codex/PREFLIGHT.md`.

## G2 validation

- Shared baseline checks pass after correcting the generated Next ESLint configuration. Stub rehearsal covered NO-GO, eligible merge, rejected review, red CI, fix handoff, F4 park and eval.
- Live local fixture run `10fea9cc-31c3-4d08-8da0-f95a757666d4` paused at `spec-handoff`. Its fixture spec files are committed in the local disposable worktree. Resume with `SIM_STATE=/workspace/scratch/codex-g1-rerun/resume-rehearsal scripts/archon.sh approve 10fea9cc-31c3-4d08-8da0-f95a757666d4 'Fixture specification ready'`.
- Rehearsal run `10fea9cc-31c3-4d08-8da0-f95a757666d4` resumed the original run, completed `spec`, and paused at `spec-approval`. Reject this local fixture before G3 with `SIM_STATE=/workspace/scratch/codex-g1-rerun/resume-rehearsal scripts/archon.sh reject 10fea9cc-31c3-4d08-8da0-f95a757666d4 'End local rehearsal'`.

## G3 feature dispatch

- F1 issue [#28](https://github.com/yogex/lab/issues/28), branch `simulation/codex-f1-28`, worktree at `/workspace/scratch/codex-g1-rerun/f1/worktree`, base `2599bc5`. Archon build run `72faa438-785a-466a-9074-8ce65cf5047c` paused at the Mode B specification handoff. Current integration is `2599bc5`.
- Resume the F1 gate with `SIM_STATE=/workspace/scratch/codex-g1-rerun/f1 scripts/archon.sh approve 72faa438-785a-466a-9074-8ce65cf5047c 'Spec Kit artifacts committed'` after verifying the three spec files are committed in the feature worktree.
- F1 specification exists at `5906c18e0cee3f10945f98f58f2e143e0b174399`. Actual Spec Kit plan and tasks scripts ran. Build run `72faa438-785a-466a-9074-8ce65cf5047c` paused at `spec-approval` after the handoff. Next command uses the same run ID with `scripts/archon.sh approve` and the F1 state path above.
- F1 specification gate approved and logged as medium. The same run paused at `implement`. The Mode B implementation is underway. Before resuming, commit the generated migration, app change and tests in `simulation/codex-f1-28`.
- F1 implementation candidate `c6935e17bb76aefa08583dd4a49ea7cb47383915` is committed. Resume build `72faa438-785a-466a-9074-8ce65cf5047c` through the implementation handoff, then launch `SIM_STATE=/workspace/scratch/codex-g1-rerun/f1 scripts/archon.sh run codex-ship --json`.
- F1 ship run `b157fb26-80fa-4605-8494-bd14437e7e0a` cancelled at local-red. Type checking and the production build rejected the untyped Payload field validator. Next command is `SIM_STATE=/workspace/scratch/codex-g1-rerun/f1 scripts/archon.sh run codex-ci-fix --json`. One shared fix round will be consumed. No PR exists.
- F1 shared fix round 1 reserved through Archon run `33be6832-9264-47e7-9037-41b6cb2df4c8`. Fix candidate `52e2ee97a872a30d46e81a663234e4a8f1e05ceb` annotates the title validator input. Resume the fix gate, then rerun `SIM_STATE=/workspace/scratch/codex-g1-rerun/f1 scripts/archon.sh run codex-ship --json`. PR remains unavailable.
- F1 ship run `c96ea79c-e059-4990-bd4b-d9bbbaf30429` cancelled at local-red. All four todo journeys reached the expected inline error, but the generic alert locator also matched Next's global route announcer. Reserve the second and final shared fix with `SIM_STATE=/workspace/scratch/codex-g1-rerun/f1 scripts/archon.sh run codex-ci-fix --json`. The changed test must be in the fresh review pack.
- F1 final fix reserved in `7b8fb542-98ec-4d6b-816a-76496ad413f7`; candidate `75dcead66b8590f5dcd71c8582a5d210dfff76c4`. The test edit narrows the alert locator to the actual application region and preserves the exact assertion. Resume the repair gate, then run `SIM_STATE=/workspace/scratch/codex-g1-rerun/f1 scripts/archon.sh run codex-ship --json`. The initial run and both allowed fix rounds are accounted for.
- F1 exact head `75dcead66b8590f5dcd71c8582a5d210dfff76c4` passed the shared checks on the third attempt. Ship run `d392e9cd-6719-4a4e-a819-f2b6b95fbab6` stopped at `blocked-review`. Fresh reviewer `01a2292e-c28a-7f10-8385-e40a6067f181` could not refresh its token. No PR, CI or approval. Preserve the candidate branch and continue dependent specifications.

- F2 issue [#29](https://github.com/yogex/lab/issues/29), branch `simulation/codex-f2-29`. Build run `6ec72924-8477-4bcf-9066-d7e54f29e0ff` paused at `spec-handoff`. Resume after committing its Spec Kit artifacts with `SIM_STATE=/workspace/scratch/codex-g1-rerun/f2 scripts/archon.sh approve 6ec72924-8477-4bcf-9066-d7e54f29e0ff "Spec Kit artifacts committed"`.
- F2 spec candidate `9a196b967159693df98316c293e6025ab115fa27` reached `spec-approval`. The F1 todo collection and list is absent from integration. Confirm the dependency hold with `SIM_STATE=/workspace/scratch/codex-g1-rerun/f2 scripts/archon.sh reject 6ec72924-8477-4bcf-9066-d7e54f29e0ff "Dependency not integrated"`.
- F2 `6ec72924-8477-4bcf-9066-d7e54f29e0ff` is blocked at `spec-approval` by its dependency. Published spec-only branch `simulation/codex-f2-29` at `9a196b967159693df98316c293e6025ab115fa27`. No implementation or PR. Recreate the worktree from the published branch, update it by merge after the prerequisite lands, and rerun `scripts/archon.sh run codex-build --json` with the same issue and state.

- F3 issue [#30](https://github.com/yogex/lab/issues/30), branch `simulation/codex-f3-30`. Build run `12c4e3b5-3a2a-45cc-b47d-586763d17323` paused at `spec-handoff`. Resume after committing its Spec Kit artifacts with `SIM_STATE=/workspace/scratch/codex-g1-rerun/f3 scripts/archon.sh approve 12c4e3b5-3a2a-45cc-b47d-586763d17323 "Spec Kit artifacts committed"`.
- F3 spec candidate `489b505c43ea1ab1b69c791eec798e96c0483b15` reached `spec-approval`. The F1 todo list and F2 calendar is absent from integration. Confirm the dependency hold with `SIM_STATE=/workspace/scratch/codex-g1-rerun/f3 scripts/archon.sh reject 12c4e3b5-3a2a-45cc-b47d-586763d17323 "Dependency not integrated"`.
- F3 `12c4e3b5-3a2a-45cc-b47d-586763d17323` is blocked at `spec-approval` by its dependency. Published spec-only branch `simulation/codex-f3-30` at `489b505c43ea1ab1b69c791eec798e96c0483b15`. No implementation or PR. Recreate the worktree from the published branch, update it by merge after the prerequisite lands, and rerun `scripts/archon.sh run codex-build --json` with the same issue and state.
- F4 issue [#31](https://github.com/yogex/lab/issues/31) verified against the reference text. Next run `SIM_STATE=/workspace/scratch/codex-g1-rerun/f4 scripts/archon.sh run codex-build --json` routes the high tier to the park gate.
- F4 issue [#31](https://github.com/yogex/lab/issues/31), run `797c2f20-33cd-46c2-ba07-6e9c1fdb76c2`, parked at `park-high` and labeled `awaiting-human`. Exact design decision and human resume steps are in `decisions/PENDING.md`.
- G3 retained the F1 candidate and F2 and F3 specs on their remote branches. F1–F4 have no PR. G4 now runs against the integrated baseline. Next command `SIM_STATE=/workspace/scratch/codex-g1-rerun scripts/archon.sh run codex-eval --json`.
- Archon eval `06ee09b2-b483-4967-a5aa-87f3326dc009` completed against `451cdea47d8bd884368d83c181cbf96e627c3771`. Scorecard issue [#32](https://github.com/yogex/lab/issues/32). Baseline checks and four Chromium smoke repetitions passed. No integrated product journeys were present.
- G5 artifacts assembled. Before external reporting, verify the prompt lock again, attempt the scoped verifier, scan the resulting tree and history, and verify the final diff path allowlist.
- G5 exact locked prompt passed `git diff` and SHA-256. Scoped standalone session `01a22937-825a-7811-a18b-e3af29707949` failed token refresh. Verification is pending. Next command after authentication is `scripts/run-verifier.sh` from a clean checkout of the recorded review head.

### Restore the F1 review handoff

Restore valid Codex authentication and install the pinned tools. From a clean checkout of this integration branch, set a persistent state location and reattach the verified F1 candidate.

```bash
git fetch origin refs/heads/simulation/codex-f1-28:refs/remotes/origin/simulation/codex-f1-28
git rev-parse --verify 75dcead66b8590f5dcd71c8582a5d210dfff76c4
cd orchestrator-sim-codex
export SIM_STATE=/tmp/codex-f1-28-state
mkdir -p "$SIM_STATE/attempts/"{1,2,3}
git show-ref --verify --quiet refs/heads/simulation/codex-f1-28 ||
  git branch simulation/codex-f1-28 origin/simulation/codex-f1-28
git worktree add "$SIM_STATE/worktree" simulation/codex-f1-28
test "$(git -C "$SIM_STATE/worktree" rev-parse HEAD)" = 75dcead66b8590f5dcd71c8582a5d210dfff76c4
cp evidence/f1/feature.json "$SIM_STATE/feature.json"
cp evidence/f1/local-verdict.json "$SIM_STATE/local.json"
cp evidence/f1/fix-rounds.json "$SIM_STATE/fixes.json"
for round in 1 2 3; do
  cp "evidence/f1/check-$round.json" "$SIM_STATE/attempts/$round/checks.json"
  cp "evidence/f1/verdict-$round.json" "$SIM_STATE/attempts/$round/verdict.json"
done
scripts/feature-issue.sh F1 "$SIM_STATE"
scripts/archon.sh run codex-ship --json
```

The ship route may reuse the recorded green checks only at the exact clean F1 head. It still requires fresh review, a PR into `simulation/codex` and required green CI at that head before any normal-tier merge. Keep F4 parked for the owner.
- G5 readout interaction passed on Chromium at 390 px. Screenshot manifest verified. Gitleaks scanned the archived tracked tree, all local Git refs and the archived simulation evidence with zero matches. See `evidence/cleanup.txt`. Next external transition is creating or reusing the report issue and opening the review PR into `master` after validating its allowed paths.
- G5 cleanup verified. The report is open as [#33](https://github.com/yogex/lab/issues/33). Published feature candidates/specs remain on their remote branches. Final review is ready for the scope-checked PR into `master`.
- Review PR [#34](https://github.com/yogex/lab/pull/34) is open from simulation/codex into master. Its initial head `d5bbfdac5b7b767e2e3357c3169dcb1b13c58ac0` had 124 paths, all under orchestrator-sim-codex/ or the one path-filtered workflow. The report is https://github.com/yogex/lab/issues/33. Final handoff recorded at 2026-11-29T21:34:14Z UTC.
- Review PR #34 initial exact-head CI failed during checkout because the existing monorepo gitlink `learn-capacitor-next` has no URL in `.gitmodules`. The path-filtered workflow now fetches the verified PR head and master without recursing into submodules. Retry runs on the published child commit. [Initial Actions run](https://github.com/yogex/lab/actions/runs/46312886475)
