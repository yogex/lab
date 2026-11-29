# Instructions for the Codex simulation

Read this whole file, then follow it. It states goals and constraints, not procedures: how to reach them is your call.

**How to start:** from the repository root, check out the branch `simulation/codex`. If that branch does not contain the folder `orchestrator-sim-claude/` (it may have been cut before that folder reached `master`), merge `master` into it with a merge commit. Do not rebase. Then work through the goals below.

---

## Setup (set; do not change)

- ORCHESTRATOR: Claude Code (cloud session). It designs the harness (Archon workflows, `AGENTS.md`, CI, constitution), answers gates as the simulated human, fixes harness failures, and writes the evidence, report and readout.
- AGENT: Codex. AGENT CLI: codex. NEW-SESSION COMMAND: codex exec (headless, fresh context). Codex does every prompt step: spec, clarify, plan, tasks, implement, fix rounds and review. The orchestrator writes no product code, specs or reviews. So MODE B and the Spec Kit MODE B substitute in G1 do not apply to this run: if Codex cannot run prompt steps through Archon, write NO-GO.
- ARCHON PROVIDER: codex. SPEC KIT INVOCATION: $speckit-<command>. INSTRUCTIONS FILE: AGENTS.md.
- INTEGRATION BRANCH: simulation/codex.
- DELIVERABLE FOLDER: orchestrator-sim-codex/ at the repository root (flat, next to orchestrator-sim-claude/).
- HIGH_IMPACT_POLICY: park. (The alternative is answer-and-flag. See goal G3.)

## The exercise

An overnight, unsupervised simulation to validate my build engine (SDLC) and to test whether Archon can be extended into an eval engine. The product is a stand-in for my real startup. A Claude run of the same exercise is finished. This run tests a different split: Claude Code orchestrates and Codex does the token-heavy work. Its question is whether that split works end to end. Set numbers beside the Claude run where useful, but do not present it as a like-for-like comparison.

## The repo

- yogex/lab is an experimental monorepo, not a throwaway repo. `master` is the default branch. Old unrelated exercise folders sit at the root. Never touch them.
- Reference, read-only: the Claude run is in `orchestrator-sim-claude/` on `master`. Start with its README. It has a report, a claim ledger, decision logs, a scorecard, a screenshot script, a readout template, and the exact issue text (`evidence/runs/f1.txt` to `f4.txt`). Use the same issue text. Its own brief is `orchestrator-sim-claude/INSTRUCTIONS.md`. Do not copy its numbers.
- An earlier Codex attempt is on the branch `simulation/codex-blocked` (it stopped at preflight). Read its preflight notes if useful. Do not modify or merge that branch.
- Work on `simulation/codex`. Never push to `master` and never merge into `master`. No history rewrite, rebase, squash or force-push. Never commit `.env`, databases or secrets.
- **Final outcome:** everything this run produces ends up under `orchestrator-sim-codex/`, and the rest of the repository root stays as it is. The one allowed exception is a CI workflow file in `.github/workflows/` (for example `orchestrator-sim-codex.yml`), because GitHub only runs workflows from there. Path-filter it to your folder. Whether you build in place or move things at the end is your decision. If you move anything, do it in one commit of pure renames (100% similarity, no content changes), and do not rewrite history.
- This file stays where it is.

## Product: a todo + calendar web app

- Stack: Next.js (TypeScript), Payload CMS v3 inside Next, SQLite (Payload's SQLite adapter), Playwright end-to-end tests at desktop and phone sizes.
- Four features, each a GitHub issue with acceptance criteria and a risk tier (F1, F2, F3 normal; F4 high). Label them `sim:codex`.
  - F1: todo collection; list, add, complete, delete.
  - F2: due dates; month calendar view.
  - F3: responsive layout; Playwright journeys for F1 and F2 at desktop and phone sizes.
  - F4: sign-in with Payload's users collection; each user sees only their own todos.
- Out of scope: reminders, sharing, recurring todos, deployment.

---

## Goals

### G1. Prove the prerequisites before building

Do not start the exercise until they pass. Record every check in `PREFLIGHT.md` as a table: check | required? | command | result (pass, fail, or pass via substitute) | evidence. Show substitutions honestly. Required capabilities:

- GitHub write access: create and then delete a label, an issue and a branch (use a unique prefix). List anything you cannot delete. Never claim a deletion you did not see.
- GitHub Actions: a trivial workflow starts.
- Node and package tooling that meets Payload v3's minimum.
- A scratch Next.js + Payload + SQLite app installs, builds, migrates and starts.
- Playwright installs Chromium and WebKit and runs one trivial test headless. If a browser cannot be installed here, say so, and say where it can run instead.
- A secret scanner installs and runs.
- Spec Kit installs and its commands run headless with Codex.
- Archon installs (release binary preferred, source install otherwise; say which; pin the version; `ARCHON_TELEMETRY_DISABLED=1`). Its doctor passes. A one-node bash workflow runs. An approval or attention gate pauses and can be answered from the CLI.
- Archon runs a prompt step through the codex provider. Pass means MODE A (Archon runs every step). If it fails only on authentication, MODE B: Archon runs order, gates, bash checks and worktrees, and you perform each prompt step yourself, exactly as Archon would send it, then advance the run. MODE B counts as a pass; record it.
- A zero-context verifier can start as a new session. If not, it runs as a subagent given only the verifier prompt, and you record the weaker isolation.
- Where the work can live: test whether Archon, Spec Kit and AGENTS.md discovery work from inside `orchestrator-sim-codex/`. Record the answer and what you chose.
- Lock the verifier prompt (text at the end of this file): write it to `verification/VERIFIER_PROMPT.md`, commit it with the message "Lock verifier prompt", and record the commit SHA and sha256 in `PREFLIGHT.md`. The correct sha256 is `073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa`. Never edit the file afterwards.
- Optional, note any degradation: Lighthouse against a local page; reading Archon's run-history database (SQLite) with sqlite3.

Run `codex exec` first. The earlier attempt hit "access token could not be refreshed".

**Substitutes.** Most required checks have an allowed substitute. A check that passes via its substitute counts as a pass. Record it as "pass via substitute" and say what was lost.

- GitHub write access: if `gh` or `git push` is refused, use another authenticated GitHub tool (for example a connector). The probe branch may use any name the environment lets you push.
- GitHub Actions: if no probe branch can be created, start the trivial workflow on `simulation/codex`, path-filtered or by `workflow_dispatch`.
- Playwright WebKit: if it cannot launch here, it runs in CI only. Chromium must still pass locally.
- Secret scanner: any maintained scanner counts, installed any way that works.
- Spec Kit: if the official repo cannot be cloned, install it from a release archive, a package, or the environment's setup script. If `codex exec` cannot authenticate, you run its commands yourself, as in MODE B.
- Archon codex provider: MODE B, as above.
- Verifier: a subagent given only the verifier prompt. If neither a new session nor a subagent can start, record the verifier as pending. It runs in G5 once authentication works. This is not a NO-GO.
- Discovery inside `orchestrator-sim-codex/`: explicit flags such as `--folder` or `--cwd` count as a pass.

These have no substitute: Node tooling, the scratch Payload app, Chromium, Archon install, doctor, bash workflow and CLI gate, and the verifier lock.

**Attempts.** An attempt that fails because of a mistake in your own command (a wrong flag, `curl` without `-L`) does not count. Fix it and retry.

**GO / NO-GO.** Write NO-GO only if a required check fails after 2 attempts and its substitute also fails, or it has no substitute. Then give the exact error and a suggested fix, open an issue titled "Preflight: NO-GO", and stop. Otherwise write GO with the mode, the verifier method and every substitute used, clean up scratch folders, and continue.

### G2. A build engine that takes one issue to a reviewed PR

Archon workflow plus Spec Kit: spec (specify, clarify, plan, tasks) -> approval gate -> implement (loop until tasks are done) -> plain checks -> fix rounds (at most 2) -> review (Spec Kit converge, in a fresh context) -> PR -> merge gate.

- Plain checks: install (frozen lockfile), typecheck, lint, unit tests, Playwright, secret scan. GitHub CI runs the same checks on every PR.
- One branch and one git worktree per feature. PRs only.
- Roles (spec writer, builder, reviewer) each run in a fresh context.

Qualities the engine must have:

- One failed step does not cancel or lose finished work.
- The reviewer sees only the issue, spec, diff and check results, and cannot change or run anything. A tool restriction enforces it, not only a prompt. The reviewer is told which test files a fix round changed and must rule on them.
- What gates locally is what CI runs, and a CI-only failure can be diagnosed from the CI log alone.
- No secret reaches git or any log. Generate `PAYLOAD_SECRET` locally.
- A flaky test is caught before merge.
- A usage limit, rate limit or crash leaves a committed `CHECKPOINT.md` (done, next, exact resume commands) after every gate, and the run can resume from it.
- No test is skipped, deleted or weakened to get a green check.

Write `AGENTS.md`, the CI file, an issue template and the Spec Kit constitution.

### G3. Run F1 to F4 through the engine, in order

Act as a SIMULATED HUMAN at gates, because I am asleep. Log every gate answer in `decisions/SIMULATED.md`: question, choice, reason, Archon run ID, impact rating.

Rate each decision with these questions, in order. If unsure, rate one level up.

- **High:** it touches sign-in, sessions, access to someone's data, secrets or personal data, or it is hard to undo after merge, or it approves or merges high-tier work.
- **Medium:** it changes behaviour users depend on, the data model, or the engine's checks, reviews or gates.
- **Low:** wording, layout, ordering, a default.

Low is answered and logged. Medium is answered with a reason, for my review later. High follows HIGH_IMPACT_POLICY:

- **park:** do not answer. Write the question, the options and your recommendation to `decisions/PENDING.md`, mark that feature awaiting-human, and carry on with other features.
- **answer-and-flag:** answer with the safest option, mark it UNCONFIRMED HIGH, and never merge that feature.

Merge normal-tier PRs (F1 to F3) into `simulation/codex` once CI is green and the fresh review approves. Never merge the high-tier PR (F4); leave it open with a test checklist for me. A failing check gets up to 2 fix rounds. On a third failure, label the issue `blocked`, record why, and move on.

### G4. An eval engine

An Archon workflow that runs the Playwright journeys (and Lighthouse if available) against a local build, reads Archon's run history, and writes `eval/SCORECARD.md` and `eval/METRICS.json`, then opens the scorecard as an issue. Record what worked, what needed workarounds, and what Archon cannot do without changing Archon itself.

Per feature, measure: Archon runs, steps run, fix rounds, review rounds, failed local check runs, failed CI runs, active minutes (non-gate steps), wall minutes (including gate waits and pauses), agent cost as Archon recorded it, whether the first run was clean (issue to PR in one run with no harness failure), tests passed.

`eval/METRICS.json` fields:

    {"agent":"codex","orchestrator":"claude",
     "preflight":{"result":"GO|NO-GO","mode":"A|B|null","verifier_method":"new session|subagent|null","runs_from_folder":"yes|no|null"},
     "features":[{"id":"F1","issue":n,"tier":"normal|high","pr":n|null,"merged":bool,"archon_runs":n,"steps_run":n,
                  "fix_rounds":n,"review_rounds":n,"failed_local_check_runs":n,"failed_ci_runs":n,
                  "active_min":x,"wall_min":x,"cost_usd":x|null,"first_run_clean":bool,"tests_passed":n|null}],
     "eval":{"journeys_passed":n,"journeys_total":n,"lighthouse":[{"page":"/","form":"mobile","perf":n,"a11y":n}]},
     "run":{"usage_limit_minutes_lost":x,"secrets_in_logs":n,"decisions_high":n,"decisions_medium":n,"decisions_low":n,"harness_bugs_found":n,
            "orchestrator_steps_that_wrote_product_code":n,"orchestrator_cost_usd":x|null},
     "verification":{"verified":n,"overstated":n,"contradicted":n,"unverified":n,"omissions":n}}

### G5. Evidence, report, independent verification, readout, cleanup

- **Evidence:** save it as you go. Trimmed command outputs (20 lines or fewer), Archon run IDs and exported run records (the database is local), CI run URLs, commit SHAs, PR and issue numbers. Every number comes from a log, run record or measured timestamp. Otherwise label it "estimate". Label opinions "judgement". Mark recommendations Certain, Likely or Guessing. Write "N/A" where you could not measure. Keep a claim ledger in `EVIDENCE.md` (claim ID | statement | evidence), and give every claim in the report an ID like [C12].
- **`SIMULATION-REPORT.md` headings, in this order:** Summary; Setup used; Division of work (what Claude did, what Codex did, and any step where the orchestrator had to do worker work, with why); Timeline; Simulated decisions and approvals (with impact counts and any parked decisions); Checks (failures, fix rounds, what slipped past); Review quality; Harness friction, ranked by time lost; Eval engine: can Archon carry it?; Phone vs proper screen; Top 5 changes before using this on a real startup (each with before, after, why); Screenshots; Verification; Author's response.
- **Screenshots as proof:** after the run, take Chromium screenshots of the built app with a script you commit (the Claude run has one in `orchestrator-sim-claude/scripts/screenshots/`). Show F1 to F3 at desktop and phone sizes, and F4's signed-out redirect, two users each seeing only their own todos, and the API results as a table. Use sample data and throwaway users. State that they were taken after the run, on Chromium only, and at which commit. Keep a manifest of sha256 sums.
- **Verification:** start the verifier as a new session with the contents of `verification/VERIFIER_PROMPT.md` as its only prompt. Give it no summary and no hints. Allow it read tools, git, jq, sqlite3 and curl (the GitHub API can be read without authentication if the repo is public), and write access to `verification/FINDINGS.md` only. Confirm the prompt file is unchanged since its lock commit (git diff and sha256) and record that. If it hits a usage limit, record that and run it again later. Do not edit `verification/FINDINGS.md`. Then add "Verification" (quote its counts, link the file) and "Author's response" (for each Contradicted or Overstated claim, correct the report or explain why you disagree, with evidence; answer its omissions). Label anything added after the verifier ran as not checked by it.
- **Readout:** one self-contained interactive page, `readout/index.html`, with five tabs (Outcome, Trade-offs, Improvements, Path forward, Apply to the real startup), in the style of `orchestrator-sim-claude/readout/claude-readout.html`, with your own data. The Apply tab makes no assumptions about the startup and works from the reader's answers.
- Open the final report as an issue titled "Simulation report" (label `sim:codex`). Its first paragraph gives the verification counts and the top 3 problems.
- **Clean up:** delete scratch folders, temp files, `node_modules`, build output and local databases. Scan the tree and git history for secrets; if you find any, stop and report. Remove the test labels, branches and issues you created, if you can, and list what you could not remove.
- Add `orchestrator-sim-codex/README.md`: what the run was, its result, how to read it, that paths in the report and ledger are relative to the folder, whether it runs in place, the CI path filter, and how to re-run the verifier.

## Finish

Open a PR into `master` from a branch of your choice with the final state. It should add only `orchestrator-sim-codex/` and, if you used one, the path-filtered workflow file. **Do not merge it.** I merge it with "Create a merge commit". Tag the final commit if you can push tags. Reply in at most 15 lines: commit SHAs, PR and issue links, what is finalised, what is blocked or parked, what you could not clean up, and the decisions I still have to make.

## Limits and rules

- On a usage or rate limit, commit `CHECKPOINT.md` and stop cleanly. If one step is stuck for 45 minutes, mark it blocked, say why, and move on.
- Touch nothing outside this repo. No production or real user data.
- If `gh` is unauthenticated, say so, use another authenticated GitHub tool, and record the substitution. Never invent a PR or issue number.
- If a step fails twice, mark it blocked and move on. Do not take a step that a safety check refuses by splitting or rewording it; report it instead.

---

## VERIFIER_PROMPT.md content (write exactly this)

```
You are an independent verifier. You have no prior context about this work and must not ask for any. Your inputs are only this repository and its GitHub issues, PRs and CI runs.
Task: check the claims in SIMULATION-REPORT.md against the evidence.
1. For every claim (each statement of fact, number, result or conclusion), find its row in EVIDENCE.md, open the evidence (file, commit, PR, issue, CI run, Archon run record), and where practical re-run the command.
2. Mark each claim:
   - Verified: the evidence supports the claim as written
   - Unverified: no evidence, or it is missing or won't load
   - Contradicted: the evidence says something different
   - Overstated: the evidence supports a weaker version of the claim
3. Independently check the repo for important results the report leaves out: failing checks, blocked issues, unmerged PRs, skipped steps, secrets committed.
4. Write your findings to verification/FINDINGS.md: a summary with counts per status, then a table: claim | status | evidence checked | note. Then a section "Omissions". Commit it with message "Verifier findings".
Do not edit any other file. Be specific and literal; when unsure, mark Unverified, not Verified.
```
