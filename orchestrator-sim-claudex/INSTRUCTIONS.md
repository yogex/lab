# Instructions for the claudex simulation

Read this whole file, then [DESIGN.md](https://github.com/yogex/lab/blob/37ed54f/orchestrator-sim-claudex/DESIGN.md) (the design as it stood for this run; the current one is [harness/DESIGN.md](harness/DESIGN.md)) and [PLAN.md](PLAN.md). This file sets goals, rules and what to hand back. DESIGN.md says how the engine works and PLAN.md gives the order of work. Where they disagree, this file wins. Paths are relative to this folder unless they start with the repository root.

**How to start:** from the repository root, create the branch `simulation/claudex` from `master` if it doesn't exist. Otherwise check it out and merge `master` into it with a merge commit. Do not rebase. Then read `CHECKPOINT.md` if it exists and resume from it.

---

## Setup (set; do not change)

- ORCHESTRATOR: Claude Code, this cloud session. It designs the harness, answers gates as the simulated human, fixes harness failures, opens PRs and writes the evidence, report and readout. It writes no product code, specs-by-hand or reviews. Count every exception in `orchestrator_steps_that_wrote_product_code`.
- WORKER: Codex CLI 0.172.0, `codex exec` (headless, fresh context), signed in with the owner's ChatGPT account by device login on this machine. Never copy `~/.codex/auth.json` anywhere. Codex does implement, fix rounds and address-review rounds.
- CLAUDE STEPS: spec, clarify, plan and review run as Archon nodes on the claude provider, with the model and effort per step in DESIGN.md section 5a.
- ENGINE: Archon v0.17.1, `ARCHON_TELEMETRY_DISABLED=1`. Spec Kit for constitution, specify and clarify. Superpowers v7.0.2 skills vendored at a pinned commit and read by path, never installed as a plugin (SKILLS-EVAL.md).
- INSTRUCTIONS FILE: `AGENTS.md`, plus `CLAUDE.md` containing `@AGENTS.md`.
- INTEGRATION BRANCH: `simulation/claudex`. DELIVERABLE FOLDER: `orchestrator-sim-claudex/`.
- HIGH_IMPACT_POLICY: park (DESIGN.md section 8).
- ENVIRONMENT: the `lab` cloud environment. Its network allows package registries, `api.openai.com`, `auth.openai.com` and `chatgpt.com`. Its setup script installs bubblewrap and Codex. Anything else you need, ask for through the environment tools when a request is refused, not before.

## The exercise

Prove that a split works end to end: Claude Code orchestrates and designs, Codex does the token-heavy build work, Archon runs the workflow. The product is a stand-in for the owner's real startup. Two earlier runs are the reference, read-only:

- `orchestrator-sim-claude/`: Claude did everything. F1–F3 merged, F4 PR open. Use its issue text (`evidence/runs/f1.txt` to `f4.txt`).
- `orchestrator-sim-codex/`: Codex did everything in MODE B. GO, but no feature PR opened. Read its report for what went wrong: Codex token refresh blocked the fresh reviewer, two F1 check failures used the fix budget, WebKit was missing locally, and F2–F3 stalled behind F1.

Set numbers beside both runs where useful. Do not present it as a like-for-like comparison and do not copy their numbers.

## The repo

- yogex/lab is an experimental monorepo. Old exercise folders at the root: never touch them. The two earlier simulation folders: read only.
- Never push to `master` or merge into it. No history rewrite, rebase, squash or force-push. Never commit `.env`, databases, `auth.json` or secrets.
- Everything this run produces lives under `orchestrator-sim-claudex/`. The one exception is `.github/workflows/orchestrator-sim-claudex.yml`, path-filtered to this folder and the workflow file.
- This file, DESIGN.md and PLAN.md: don't edit them during the run. Record disagreements in the report.

## Product

Same as the earlier runs: a todo + calendar web app. Next.js (TypeScript), Payload CMS v3 inside Next, SQLite, Playwright at desktop and phone sizes.

- F1 todo collection: list, add, complete, delete. Normal tier.
- F2 due dates and a month calendar view. Normal tier.
- F3 responsive layout; Playwright journeys for F1 and F2 at desktop and phone sizes. Normal tier.
- F4 sign-in with Payload's users collection; each user sees only their own todos. High tier.
- Label every issue `sim:claudex`. Out of scope: reminders, sharing, recurring todos, deployment.

**Dependencies.** F2 builds on F1, F3 on F1 and F2, F4 on F1. Start a feature from the integration branch once the features it depends on are merged. If one is green and approved but waiting only on CI or a merge gate, start the next from that feature's branch and say so in its PR. Don't let one parked feature stall the rest when a stacked branch would do.

---

## Part A: attended (the owner is awake)

### A1. Preflight

Run PLAN.md Phase 0 and record every check in `PREFLIGHT.md` as a table: check | required? | command | result (pass, fail, or pass via substitute) | evidence. Run `codex exec` first. If it fails on login, ask the owner for a fresh device login and wait; don't proceed.

Substitutes are allowed as in `orchestrator-sim-codex/INSTRUCTIONS.md` G1, with two changes: MODE B is not allowed (if Codex can't run Archon nodes, it's NO-GO), and the verifier is a fresh `codex exec` session.

Lock the verifier prompt: write the text at the end of this file to `verification/VERIFIER_PROMPT.md`, commit it with the message "Lock verifier prompt", and record the commit SHA and sha256 in `PREFLIGHT.md`. The sha256 must be `073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa`. Never edit the file afterwards.

GO or NO-GO goes in `PREFLIGHT.md`. On NO-GO, open an issue "Preflight: NO-GO" with the exact error and a suggested fix, and stop.

### A2. Harness

Run PLAN.md Phase 1: scripts, workflows, prompts, models per node, the F0 smoke feature through all four paths (clean, forced check failure, forced review rejection, forced gap), and a resume from `CHECKPOINT.md`. Reuse what works from the earlier runs' scripts, credited in a comment, but don't import their bugs (DESIGN.md section 6).

Build it reusable (DESIGN.md section 3a): reusable parts in `harness/`, this repo's settings in `project/claudex.yaml` and `project/hooks/`. No product names, paths or commands inside `harness/`. The F0 smoke runs against `harness/fixture/`. The second-repo install (PLAN.md Phase 5) is not part of this run: it comes after the sim, using what the run teaches.

Open a harness PR into `simulation/claudex` with green CI, and the F0 evidence on the fixture. **Stop.** The owner reviews and merges it. Write `CHECKPOINT.md` with the exact command to start Part B.

## Part B: unattended (overnight)

### B1. Features F1 to F4

Run PLAN.md Phase 2 in order, one branch and one worktree per feature. If a feature needs a harness change, make it in `harness/` without product names, and re-run the fixture smoke before continuing:

- Gates by impact (DESIGN.md section 8). Log every answer in `decisions/SIMULATED.md`: question, choice, reason, Archon run ID, impact rating. High goes to `decisions/PENDING.md`.
- Gaps during build (DESIGN.md section 8a): gap files, triage, `decisions.md` per feature, `gap` issues for big gaps, counts and the one brief-quality message.
- Merge normal-tier PRs into `simulation/claudex` once CI is green and the fresh Claude review approves. Never merge F4: leave its PR open with a test checklist.
- Up to 2 fix rounds per check failure. On a third failure, label the issue `blocked`, record why, move on.
- No test is skipped, deleted or weakened to get green. A flaky test blocks the merge.

### B2. Eval

Run PLAN.md Phase 3 step 1. `eval/SCORECARD.md` and `eval/METRICS.json`, then open the scorecard as an issue. `METRICS.json` uses the field list in `orchestrator-sim-codex/INSTRUCTIONS.md` G4, with `"agent":"codex","orchestrator":"claude"`, plus:

- per node: `provider`, `model`, `effort`, `input_tokens`, `output_tokens`, `cost_usd` (null where not recorded, never estimated)
- per feature: `gaps_at_clarify`, `gaps_mid_build`, and how each gap was settled
- per run: `orchestrator_steps_that_wrote_product_code`, `orchestrator_cost_usd` (null unless the platform shows it), `codex_login_failures`

### B3. Report, verification, readout, cleanup

Follow G5 of `orchestrator-sim-codex/INSTRUCTIONS.md` (evidence rules, claim ledger, screenshots, verification, readout, cleanup), with these changes:

- `SIMULATION-REPORT.md` headings: Summary; Setup used; Division of work; Timeline; Simulated decisions and approvals; Gaps during build; Checks; Review quality; Harness friction, ranked by time lost; Cost by step and model; Eval engine: can Archon carry it?; Phone vs proper screen; Top 5 changes (each with before, after, why); Screenshots; Verification; Author's response.
- Verifier: a fresh `codex exec` with the contents of `verification/VERIFIER_PROMPT.md` as its only prompt, read-only except for `verification/FINDINGS.md`. If Codex can't start, record it and run it later; don't swap in a Claude verifier without saying so.
- Readout: `readout/index.html`, five tabs as before, your own data.
- Open the report as an issue titled "Simulation report" with label `sim:claudex`. Its first paragraph gives the verification counts and the top 3 problems.
- Remove scratch folders, `node_modules`, build output, local databases, and the test labels, branches and issues you created. List what you couldn't remove.

## Finish

Push only to `simulation/claudex` and branches named `simulation/claudex-*` (harness, features, the final PR branch).

Open a PR into `master` from a branch of your choice. It adds only files under `orchestrator-sim-claudex/` and the path-filtered workflow. **Do not merge it.** Reply in at most 15 lines: commit SHAs, PR and issue links, what is finalised, what is blocked or parked, what you couldn't clean up, and the decisions the owner still has to make.

## Limits and rules

- On a usage or rate limit (Claude or Codex), commit `CHECKPOINT.md` and stop cleanly. Schedule a wake-up at the reset time if the session can.
- If one step is stuck for 45 minutes, mark it blocked, say why, and move on. If a step fails twice, mark it blocked.
- If a safety check refuses a step, report it. Don't split or reword the step to get past it.
- Touch nothing outside this repo. No production or real user data.
- Never invent a PR, issue, run ID or number. Label estimates "estimate" and opinions "judgement".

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
