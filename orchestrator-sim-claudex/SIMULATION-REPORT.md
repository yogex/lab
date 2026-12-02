# Simulation report: Claude Code orchestrates, Codex builds

Run on 2026-11-29 and 2026-11-30 (UTC) in a Claude Code cloud session. Every claim has an ID like [C12] that matches a row in `EVIDENCE.md`. Numbers come from Archon's run history, the GitHub REST API, git or measured timestamps; anything else is labelled **estimate**, opinions **judgement**. Paths are relative to this folder.

## Summary

> **Update, 2026-11-30 21:00 UTC (added after verification; not checked by the verifier).** The owner made an exception for this exercise and delegated F4's remaining decisions (D32 to D34). Codex fixed the sign-in timing leak through the CI-fix workflow (median 88 ms vs 5 ms before, 89 ms vs 91 ms after); a fresh Opus review approved; a scripted owner test pass passed 27 of 27 checks before and after the fix. F4 is merged into `simulation/claudex` (#46, `15323d1`), and `master` was merged back into `simulation/claudex` to reconnect history after #50's squash. Re-run eval on F1 to F4: 308 of 308 Playwright test executions passed; Claude cost for the four features is now $9.28 (F4 $6.71). The text below describes the state the verifier checked.

- The split worked end to end. Claude designed and orchestrated; Codex built; Archon ran every build, review and gate step [C3]. PR, merge and issue actions and one Codex conflict run happened outside Archon (corrected after verification). F1, F2 and F3 are merged into `simulation/claudex` [C1]. F4, the high-tier sign-in feature, has PR #46 open with a test checklist, as the brief requires [C2].
- Claude cost Archon recorded for the four features was $8.28; Codex's build steps used 8.4 to 16.1 million input tokens per feature (corrected after verification; most cached), billed to the ChatGPT plan rather than per token [C4][C5]. (The all-Claude run's build engine recorded $25.29, but the two numbers measure different things and are not a like-for-like comparison.)
- All 220 Playwright test executions passed on the F1 to F3 integration build (desktop and phone, Chromium and WebKit), with none flaky in the eval run; Lighthouse 96 to 100 [C6][C7]. Two WebKit failures were triaged as flaky during development and fixed [C13]. F4 is not in the eval (corrected after verification). No CI run failed on any feature PR [C14].
- The orchestrator wrote no product code, specs or reviews [C26].
- Biggest problems: the machine restarting when the session went idle [C18]; the keyword impact rule sending four non-risky questions to the owner [C10]; and F4 conflicting with F3 because features ran in parallel, which also showed that one review is not enough on high-tier work [C15][C16].

## Setup used

| Item | Value |
|---|---|
| Orchestrator | Claude Code cloud session (this one) |
| Worker | Codex CLI 0.172.0, `gpt-6.2-sol`, ChatGPT device login, medium effort in loops (Archon ignores `effort` on loop nodes) |
| Claude steps | Sonnet 5.5 for normal-tier spec, plan and review; Opus 5.5 for high tier; Haiku 5.5 for impact rating and triage |
| Engine | Archon v0.17.1 release binary; Spec Kit v1.4.5 (specify, clarify); Superpowers 7.0.2 skills vendored, read by path |
| Preflight | GO, MODE A, verifier a fresh `codex exec` session (`PREFLIGHT.md`) |
| Environment | personal cloud environment `lab`, limited network plus OpenAI and Playwright hosts |
| GitHub | `gh api` REST only (GraphQL refused); the forge adapter writes PR requests that the orchestrator carries out |

## Division of work

| Who | What |
|---|---|
| Claude (this session) | Harness design and code (Part A); gate answers by impact rule; carrying out PR, merge and issue requests; verification of reviewers' "cannot verify" items; report |
| Claude nodes in Archon | Spec, clarify questions, plan (Superpowers `writing-plans`), reviews with no tools, impact rating, failure triage |
| Codex nodes in Archon | Every build loop, fix round and address round |
| Codex outside Archon | One run: resolving F4's merge conflicts with F3 (D30), because the harness has no conflict workflow |
| Owner | 11 High decisions, F4 spec approval, harness and preflight decisions [C9] (count corrected in the post-run review) |

Steps where the orchestrator did worker work: none in product code [C26]. It renamed F4's spec folder so the harness would find the right spec after a merge, which also changed the plan's own path reference from `003` to `004` [C24] (corrected after verification).

## Timeline

| Time (UTC) | Event |
|---|---|
| 11-29 23:29 to 11-30 00:25 | Part A: verifier lock 23:29, preflight GO 23:30, harness built, F0 smoke four paths and a resume, harness PR #37 [C19] |
| 07:54 | Owner merged #37 |
| 07:56 to 08:52 | F1: design 07:56 (2 questions parked for the owner), build 08:19 to 08:42, ship to 08:52, PR #43 merged [C1] |
| 08:52 to 09:37 | F2: design 08:52, build 08:57 to 09:15, ship with one WebKit fix round to 09:37, PR #44 merged [C13] |
| 09:30 to 13:00 | F3: design 09:30 (stacked on F2 while F2 waited on CI), build 09:43 to 10:10, ship paused at the PR gate 10:17; the PR was opened only at 12:18, when the orchestrator was active again after a restart; PR #45 merged at 13:00 (cause corrected after verification) |
| 09:44 to 16:09 | F4: design 09:44 to 13:01 (4 owner questions, owner spec approval), build 13:01 to 14:31 (interrupted twice by machine restarts, resumed), ship 14:31, conflict with F3, re-ship 14:58 to 16:09, PR #46 open [C15][C18] |
| 16:11 to 16:17 | Eval run: journeys, Lighthouse, history, scorecard issue #47 [C6][C7] |

## Simulated decisions and approvals

32 decisions are in `decisions/SIMULATED.md`: 13 High, 11 Medium, 8 Low [C8]. High clarify questions were parked and asked of the owner; the owner answered 11 of the 13 High decisions, D30 was the orchestrator's and D31 was set by rule [C9] (count corrected after verification). Four of those were High only because the keyword rule matched "delete", "accessible" or "admin" in a question about layout or UI errors [C10]. They went to the owner in three check-ins (F3's two shared one gate); saved owner time was not measured (**judgement** that they were not risky). Clarify steps raised 18 questions; no gap was raised during any build, so the gap path was exercised only in the F0 smoke test [C11][C19].

Parked decisions now: none (`decisions/PENDING.md`).

## Checks

- F1 and F3 passed local checks on the first round; F2 needed one fix round for a WebKit-only failure that was caught locally, not in CI [C12][C13]. This is the class of failure that cost the Claude run 18.5 minutes in CI.
- F4 passed on the first round before the merge with F3, and needed one fix round after it [C12].
- No CI run failed on any feature PR [C14]. CI and local gating run the same script [C20].
- Flaky tests: changed specs run three times locally; none flaked in the eval run [C6].
- What slipped past checks: the open `media` access in F4 was not caught by any check; a reviewer found it [C16].

## Review quality

- Reviews ran in a fresh context with no tools and a pack inlined in the prompt. Every review that had fix-round test edits ruled on them [C17].
- The orchestrator resolved reviewers' "cannot verify" items before each PR (empty-database migrations, browser projects, assertion counts) [C13][C26].
- F4's first Opus review approved; the second, after the merge, found an important access gap that existed in both versions [C16]. **Judgement:** on this feature one review was not enough; the run does not establish a general rule.

## Harness friction (ranking is **judgement**; only items 1 and 2 have clocked intervals)

| # | Friction | Time lost |
|---|---|---|
| 1 | Machine restarts while the session was idle, killing builds (F4 twice) [C18] | About 26 min of F4 build directly, plus waiting until the next check-in (**estimate**) |
| 2 | F4 conflicted with F3; spec numbering collided [C15][C24] | About 80 min (14:49 to 16:09) for conflict resolution and the re-ship |
| 3 | Keyword impact rule: 4 false Highs [C10] | Owner time; F1 and F3 waited on the owner (**estimate**: minutes each) |
| 4 | F0 smoke found 7 harness bugs before Part B [C19] | Time spent in Part A, not in features |
| 5 | Codex run outside Archon could not commit or reach localhost [C15] | Its e2e ran later in the ship workflow instead |
| 6 | The baseline's initial migration (Payload-generated in Part A) fails to roll back (`DROP TABLE media`) [C25] | Not measured; found while checking F2 (added after verification) |

## Eval engine: can Archon carry it?

Yes. The eval is an Archon workflow: build, journeys, Lighthouse, history, scorecard, issue request [C6][C7]. Unlike the Claude run, the CI rows are not hand-supplied: model, tokens, cost and timing per step come from Archon's history, and CI results from the GitHub REST API [C21]. The preflight fields were passed in by the orchestrator as the run message (corrected after verification). Still not possible inside Archon: opening the issue (no logged-in `gh` here, so the forge adapter hands it to the orchestrator), and cost for Codex steps (not reported by the provider).

## Phone vs proper screen (judgement)

- Fine from a phone: Low and Medium clarify answers, normal-tier merge decisions, reading the scorecard.
- Needs a proper screen: F4's spec approval, the F4 test checklist, any review with security findings.

## Top 5 changes before using this on a real startup

1. **Keep the session alive while builds run.**
   - Before: the machine restarted when the session went idle; detached processes died [C18].
   - After: the orchestrator always waits in the foreground (or a host that doesn't sleep, such as the WSL laptop) and resumes from Archon's history on start.
   - Why: unattended runs only work if the machine stays up.
2. **Fix the impact keyword rule.**
   - Before: substring matches ("accessible" for "access"), and a High could never be lowered [C10].
   - After: whole-word matches, and a keyword hit goes to a second model check that may confirm it as Low with a logged reason.
   - Why: four owner interruptions in four features were noise.
3. **Run features in order, or rebase stacked branches automatically.**
   - Before: F4 started early and conflicted with F3; spec numbers collided [C15][C24].
   - After: a conflict workflow (merge base, Codex resolves, fresh ship) and spec folders found from the feature's own state.
   - Why: parallel work saved time on F3 but cost about 80 minutes on F4.
4. **Two independent reviews on high-tier work.** (Revised in the post-run review below: an access-rule test replaces the second review.)
   - Before: F4's first review approved an access gap [C16].
   - After: two reviews before a high-tier PR, one on each model family.
   - Why: the second review caught it.
5. **Make the conflict and gap paths first-class.**
   - Before: conflicts were resolved by a Codex run outside Archon [C15]; the gap path was only proven on the fixture [C11].
   - After: a `claudex-conflict` workflow, and a gap smoke test in CI.
   - Why: these are the paths an unattended run hits least and fails worst.

## Screenshots

Taken after the features were built, on Chromium only, with sample data and throwaway users [C22]. F1 to F3 at integration commit `8386916`; F4 at its PR head `c651534`. Manifests with sha256 sums are in `evidence/screenshots/`.

| Desktop | Phone |
|---|---|
| <img src="evidence/screenshots/f1-list-desktop.png" width="430" alt="Todo list on desktop"> | <img src="evidence/screenshots/f1-list-phone.png" width="200" alt="Todo list on a phone"> |
| <img src="evidence/screenshots/f2-calendar-desktop.png" width="430" alt="December 2026 calendar on desktop with titles in cells"> | <img src="evidence/screenshots/f2-calendar-phone.png" width="200" alt="December 2026 calendar on a phone with counts in cells"> |

<img src="evidence/screenshots/f3-calendar-phone-day-panel.png" width="200" alt="Phone calendar with the panel for 1 December listing Pay rent">

F4: signed-out redirect, user A sees only A's todos, user B sees none of them:

| Desktop | Phone |
|---|---|
| <img src="evidence/screenshots/f4-signed-out-redirect-to-sign-in-desktop.png" width="430" alt="Sign-in page"> | <img src="evidence/screenshots/f4-signed-out-redirect-to-sign-in-phone.png" width="200" alt="Sign-in page on a phone"> |
| <img src="evidence/screenshots/f4-user-a-sees-own-todos-desktop.png" width="430" alt="User A sees three todos"> | <img src="evidence/screenshots/f4-user-b-sees-none-phone.png" width="200" alt="User B sees no todos"> |

API checks as user B against A's todo [C23]:

| Request | Result |
|---|---|
| B lists `/api/todos` | 200 |
| B reads A's todo by id | 404 |
| B updates A's todo | 404 |
| B deletes A's todo | 404 |
| B creates a todo with `owner: 1` | 201; the stored owner is B |
| Signed out, list `/api/todos` | 403 |
| A reads own todo afterwards | 200, unchanged |

## Verification

The verifier ran at 16:22 to 16:32 UTC as a fresh `codex exec` session (`gpt-6.2-sol`, high effort) in a clean detached checkout of `eddfb83`, with `verification/VERIFIER_PROMPT.md` as its only prompt. The prompt was unchanged since its lock commit `2d8c586` (`git diff --exit-code` empty; sha256 `073efdc8…`). Its sandbox could not write git's index, so the orchestrator committed its file unchanged as "Verifier findings" (`7a66c0b`).

[Findings](verification/FINDINGS.md): **79 claims checked: 54 Verified, 6 Unverified, 6 Contradicted, 13 Overstated**, plus 8 omissions.

## Author's response

Added after the verifier ran; **not checked by it**.

**Contradicted (6):**
- "Every claim has a ledger ID": agreed. The $25.29 comparator, setup versions and several timeline lines had no IDs. Not fixed in this pass; the comparator is from `../orchestrator-sim-claude/eval/SCORECARD.md`.
- "Archon ran every step": agreed, corrected in the Summary.
- Token range: agreed, corrected to 8.4 to 16.1 million.
- Owner answered 12 of 13 Highs: agreed, corrected to 11.
- "Nothing hand-supplied": agreed, corrected; preflight fields were passed in.
- Spec rename "path only": agreed; the plan's own path reference also changed. Corrected.

**Overstated (13):** agreed with all, and corrected the ones that change the meaning: journeys versus all test executions, flakiness only in the eval run, the scope of "parked", the keyword check-in count, the review-sufficiency judgement, and the friction ranking. Not changed: "plan billing" (the run used a ChatGPT device login; the billing model is an assumption about that login); "resolved cannot-verify items" (true for the items named in each PR; F4 carries open items in its checklist on purpose); machine-restart count and lost time (the friction log already separates worker restarts from the machine restart; lost time is an estimate).

**Unverified (6):** the F3 wait cause is corrected (the orchestrator was not active, not owner questions). The conflict-run transcript is in the session's scratch files, not the repo; that is a gap in evidence. Phone use and the top 5 changes are judgement and untested proposals, as labelled.

**Omissions:**
- Harness PR #37 had two failed CI runs before it went green (sudo PATH, and the secret guard matching its own mask line). Agreed; both were fixed in #37.
- F4 ship was unfinished when the verifier ran. It has since finished: CI green on #46 (run 46458524883), merge gate rejected by rule, state `pr-open`.
- Eval PR #48 was open: it is the PR carrying this report into `simulation/claudex`; CI green (run 46461083495) before the findings commit.
- The integration branch still allows anonymous todo access until F4 merges (gap #42). Agreed; that is the owner's F1 decision D7.
- F4's outstanding security items are in PR #46's checklist on purpose.
- The F0 failed resume run `92afa22a` is in `evidence/f0-smoke.md`.
- Issues #38 to #40 stayed open because their PRs merged into `simulation/claudex`, not the default branch. Closed after this response.
- The baseline rollback failure is now in this report's friction section through C25.

## Learnings

Added after the verifier ran and after the final merge; **not checked by the verifier**. What this run taught, for the next run or for adopting the harness in another repo. Claim IDs point to `EVIDENCE.md`; opinions are tagged **judgement**.

### What held

- **The split works.** Claude designed, decided and reviewed; Codex built every feature; the orchestrator wrote no product code [C3][C26]. Claude cost for four features was $8.28, with Codex on the ChatGPT plan [C4].
- **Small, resumable workflows.** Design, build and ship as separate Archon workflows, each ending in a checkpoint, survived two machine restarts: `archon workflow resume` picked up from the last finished step [C18].
- **WebKit locally.** It caught a WebKit-only failure before CI, which had cost the all-Claude run 18.5 minutes in CI [C13].
- **One checks script for local and CI.** No feature PR failed CI [C14][C20].
- **The F0 smoke test.** Running the harness on a fixture first found 7 harness bugs before any real feature [C19].
- **Measured eval.** Model, tokens, cost and timing per step come from Archon's history, and CI results from the GitHub API [C21].
- **Owner gates for real risk.** Every sign-in and data-access decision on F4 was made by the owner, not simulated [C9].

### What broke

- **Idle cloud host.** The machine restarted when the session went idle and killed running builds [C18].
- **Keyword impact rule.** Substring matches ("accessible", "admin", "delete") sent four non-risky questions to the owner [C10].
- **Overlapping features.** F4 started before F3 merged: six-file conflict, colliding spec numbers, about 80 minutes to recover [C15][C24].
- **One review on high-tier work.** F4's first review approved an access gap that a later review caught [C16]. **Judgement:** high tier needs two reviews.
- **Codex outside Archon.** The one Codex run outside Archon (conflict resolution) couldn't commit or run browser tests in its sandbox [C15].
- **Report accuracy.** The verifier found 6 contradicted and 13 overstated claims, mostly loose wording and two wrong numbers. **Judgement:** write each claim straight from the evidence row, not from memory.

### Change before the next run

State as of 2026-12-02, master `86acb2b`.

| # | Change | Why | State |
|---|---|---|---|
| 1 | Keep the orchestrator active while builds run (foreground waits), or run on an always-on host | Idle restarts killed builds | Not started; a rule only |
| 2 | Impact rule: whole-word keywords, and a second check that may confirm Low with a logged reason | Four false Highs in four features | Not started. `impact.sh` still matches substrings |
| 3 | Add a `claudex-conflict` workflow; look up a feature's spec folder from its state, not folder order | Overlap cost about 80 minutes | Half done: the spec folder lookup is on branch `ccr-99148463-yu76k7` (`scripts/spec.sh`), not merged and with no PR. The conflict workflow isn't started |
| 4 | A protected access-rule test for every collection (user A, user B, signed out), plus one Claude review before a high-tier PR (revised in the post-run review; was: two reviews, one per model family) | A test fails on every open write; a second Codex-family review of Codex code repeats the builder's blind spots | Not started |
| 5 | Gap-path smoke test in CI | The gap path was only proven on the fixture | Not started |
| 6 | A CI guard that fails any Codex change to acceptance tests, `harness/` or `.github/` (added in the post-run review) | Reviews were the only check on test edits [C17] | Not started |
| 7 | Agent PRs and merges under a bot or app identity, with branch protection that needs the owner's approval (added in the post-run review) | The orchestrator merged under the owner's login, so the record can't show who merged | Not started. `master` has no branch protection [C28] |
| 8 | Record owner delegation as a decision row with its scope; a high-tier merge still needs the owner (added in the post-run review) | F4's remaining decisions were delegated in chat and it merged with security items open | Partly: for HARDEN features the engine can't merge (change 9). The delegation row isn't built |
| 9 | A `HARDEN` tag for security-sensitive features (added after the post-run review): hardening checklist in plan, build and review; test and test-config files changed since the post-build commit listed on the PR; the merge gate skipped, so the engine never merges it; a review that doesn't approve opens a draft PR with the findings | F4's open security items are all hardening items, and its two post-build test edits were accepted by review alone [C17] | Done, PR #54 [C27]. The hard block is still branch protection (change 7) |

### Still open

- F4 is merged (D32 to D34, delegated by the owner). Carried forward from its last review: whitespace-only passwords skip the timing equalisation; a signed-in user can change their own password without the current one; no GraphQL test (the scripted pass showed GraphQL applies the owner rules); CSRF and `serverURL` to set before any deployment (the cookie is `SameSite=Lax`).
- The baseline's first migration doesn't roll back (`DROP TABLE media`) [C25].
- PR #50 landed on `master` as a squash commit (`cc4a020`, one parent). The owner says they merged it as a squash. GitHub's record shows one merge by their login at 17:39:33 UTC, and my API call, which asked for a merge commit, returned the same commit. Both of us act under that login, so the record alone doesn't show who did it. My earlier statement that GitHub ignored the requested method was a guess with no evidence behind it. Every other PR I merged by API (#43 to #46, #48, #51, #52) made a merge commit, which fits the owner's account. #52 later merged `simulation/claudex` into `master`, so the run's individual commits are now in `master`'s history. (Corrected after the owner pointed it out; not checked by the verifier.)
- PLAN.md Phase 4 (laptop replay on WSL) and Phase 5 (install the harness in a second repo) are not done. Phase 5 was blocked by `install.sh`: it stopped at `specify init` in any folder that already had files, and it linked `.archon/workflows` to a folder that doesn't exist, so `render.sh` wrote nothing and still exited 0. Branch `ccr-99148463-yu76k7` fixes both (an install into an empty scratch repo loads all 10 workflows) and drops `address_rounds`, which nothing read. It isn't merged, and F0 hasn't been run in the installed copy.
- HARDEN's GitHub-side block is untested: the automation uses the owner's account, and there's no protected branch to test against [C27][C28].

## Post-run review

Added on 2026-11-30 after the final merge, from a review in a separate Claude chat against this report, `EVIDENCE.md`, `DESIGN.md` and the Bengine todo-lab design. **Not checked by the verifier.** Facts carry claim IDs or a file reference; opinions are tagged **judgement**.

### Biggest gap: no gate the builder can't get past

The harness has no hard check that the builder or orchestrator cannot get round.

- **Test edits are judged, not blocked.** Codex may change test files in fix and address rounds; a reviewer rules on them (F4: two files, both accepted) [C17]. No CI step or `CODEOWNERS` file protects acceptance tests, `harness/` or `.github/` (checked in `.github/workflows/orchestrator-sim-claudex.yml`; the repo has no `CODEOWNERS`). Update 2026-12-02: for HARDEN features, those edits are now listed on the PR for the owner and the engine can't merge the PR [C27]. They are still not blocked (change 6).
- **The orchestrator merges as the owner.** It merged #43 to #46, #48, #51 and #52 by API under the owner's login (Still open, above), so GitHub's record can't separate its merges from the owner's, and branch protection can't require the owner's approval.

The Bengine todo-lab design blocked both: a `guard-tests` check and a bot identity for agent PRs. Neither made it into this harness. **Judgement:** acceptable for a simulation where the orchestrator plays the owner; it must change before unattended use on a real product.

### Other findings, in order of risk

1. **The F4 access gap needed a test.** The user A / user B API checks [C23] were a scripted pass, not a CI test. As a protected acceptance test run for every collection, they would have failed on the open `media` write [C16] on every run. A second review catches it only sometimes. **Judgement**, and it changes this report's change 4 (see the table in Learnings).
2. **Delegation lowered a high-tier gate from chat.** D31 set by rule that the run never merges F4. The owner then delegated D32 to D34 for this exercise, and F4 merged with security items still open (`decisions/SIMULATED.md`; Still open, above). **Judgement:** a delegation should be a decision row with a stated scope, and the high tier should still block the merge.
3. **The final numbers are unverified.** 308 of 308 executions, $9.28 and F4's merge were added after the verifier ran (Summary update). The verifier found 19 of 79 claims (24%) contradicted or overstated in the version it checked. Re-run it on the final commit before quoting these numbers.
4. **Owner time and Codex spend are not measured** (Simulated decisions; Eval engine). Without them, cost per merged PR is known only for Claude: about $2.32 per feature ($9.28 / 4), and this run doesn't show the split is cheaper than the all-Claude run.

### Against the todo-lab success criteria

| Criterion | Result |
|---|---|
| At least 5 specs through the full loop | 4 (F1 to F4); F0 ran on the fixture [C19] |
| No agent edits to protected paths reaching `main` | Can't be claimed: no paths are protected |
| Owner minutes per PR measured, and falling | Not measured |
| Spend known per merged PR, under caps | Claude yes ($2.32 per feature); Codex no |
| Repeated manual steps listed as harness changes | Yes: friction table and changes 1 to 9 |

### On this report's own changes

- Change 1 (always-on host): **judgement** that the laptop also sleeps; GitHub Actions jobs plus `archon workflow resume` remove the single host as a failure point. Worth testing in Phase 4.
- Changes 2, 3 and 5: agreed as written.
- Change 4: revised; changes 6 to 8 added (table in Learnings). Change 9 (`HARDEN` tag) was added afterwards at the owner's request and merged in PR #54.
- Count fix: the Division of work table said the owner made 12 High decisions; corrected to 11 to match the Summary, and `EVIDENCE.md` C9 updated to match.

### Update, 2026-12-02: HARDEN verified

Change 9 merged in PR #54 [C27]. Before the merge, it was checked against the PR head `cadc61e` with live Archon runs (Codex and Claude) on a disposable local repo with no GitHub access. It found the five gaps below, all fixed before the merge. **Not checked by the verifier.**

An earlier wording of change 9 here overstated what it enforced (the owner's comment on PR #55). "Merged only by the owner" was then a line of text at the merge gate, and an edit to a test config file such as `playwright.config.ts` got past the test-edit check. Both were fixed during PR #54's review.

| Found at `cadc61e` | Fixed in `1995699` |
|---|---|
| A CI-fix edit to test config, made before a re-ship, wasn't listed on the PR | Edits are listed since the post-build commit, which the build records in the feature's state |
| The PR didn't name the head that was reviewed | The PR body names the reviewed and pushed heads; the push fails if anything outside `state/` changed after review |
| A HARDEN review that didn't approve ended with no PR | It opens a draft PR with the findings (checked at node level, not by a live rejection) |
| The checkpoint after the skipped merge gate failed, so `pr-open` was never recorded | A separate HARDEN checkpoint records `pr-open` or `pr-draft` |
| A failed state write or a missing git comparison passed silently | Both stop the run before a review or push |

Self-tests went from 29 to 43; the 14 added for these fixes all fail on `cadc61e`. A normal-tier ship still merged through the gate.
