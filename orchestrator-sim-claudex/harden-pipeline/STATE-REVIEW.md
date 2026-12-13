# Step 0: state review for issue #56

Checked against `master` at `8eea8723f82f5a6d23cdee8138e2d579951d746e` (2026-12-03, before any change). Paths are relative to `orchestrator-sim-claudex/` unless they start with `.github/` or `../`.

Status: **still true**, **changed** (true in part, or true in a different way), **already done**.

## Background claims

| # | Claim in #56 | Status | Proof |
|---|---|---|---|
| B1 | PR #54 (HARDEN tag) is merged | already done | `gh api repos/yogex/lab/pulls/54` → `state=closed merged=true merged_at=2026-12-02T21:24:37Z merge_sha=86acb2b0a51c2a2d741ae2e7c9309ff113acc419 merged_by=yogex` |
| B2 | PR #55 adds two stray screenshots at the repo root (`shots/improve.png`, `shots/outcome.png`) | changed | #55 is merged (`merged=true merged_at=2026-12-02T23:21:14Z merge_sha=8eea8723…`). `ls shots` at the repo root → `ls: cannot access 'shots': No such file or directory`. The screenshots are not on master. Nothing to do. |
| B3 | Codex can edit tests in fix rounds, and only a reviewer rules on it (C17) | changed (in part) | Still not blocked: the fix loop prompt has no path restriction (`harness/archon/templates/ship.yaml:57-76`), and no CI step or CODEOWNERS protects tests (`find . -name CODEOWNERS` → nothing). New since #56 was written: for HARDEN features the edits since `postbuild` are listed on the PR whatever the reviewer ruled (`harness/archon/templates/ship.yaml:264-268`, `CONTRACTS.md` "HARDEN"). |
| B4 | The orchestrator merges under the owner's login | still true | `gh api user --jq .login` in this session → `yogex` (the owner). `gh api repos/yogex/lab/branches/master/protection` → `{"message":"Branch not protected",...,"status":"404"}`; `gh api repos/yogex/lab/rulesets` → `[]`. Matches C28. |
| B5 | `models.build.effort.high = "high"` is configured, but Archon ignores `effort` on loop nodes, so `implement` ran at medium | changed (worse than stated) | Config: `project/claudex.json` `models.build.effort.high = "high"`. The `implement` loop node has **no `effort:` key at all** (`harness/archon/templates/build.yaml:28` `loop:`, `:57` `model: {{BUILD_MODEL}}`, no effort line); same for the ship `fix` loop (`ship.yaml:59`, `:76`). Only non-loop Codex nodes pass it (`ship.yaml:164-165`, `cifix.yaml:43-44`). Medium came from `harness/bootstrap.sh:15`, which writes `model_reasoning_effort = "medium"` to `~/.codex/config.toml`. In this fresh container that file doesn't exist yet (`grep reasoning ~/.codex/config.toml` → no file), so until bootstrap runs, loops get Codex's own default. Whether Archon v0.17.1 would honour `effort` on a loop node is what W5.1 checks. |
| B6 | There is no dependency audit, code scanner, access-matrix test or attack run | still true | `project/claudex.json` `checks[]` = install, typecheck, lint, migrate, unit, build, e2e. No `audit`, `semgrep`, `zap`, `stryker` anywhere in `harness/`, `project/` or `.github/workflows/orchestrator-sim-claudex.yml`. `todo-cal/tests/acceptance/` does not exist (`ls todo-cal/tests` → `e2e helpers int`). Gitleaks secret scan does exist (`harness/gitleaks.toml`, CI installs gitleaks 8.30.1). |
| B7 | `pnpm audit --prod` shows `sharp` <0.35.5 (high) and two `happy-dom` highs via `@payloadcms/richtext-lexical` | still true | `pnpm audit --prod --audit-level=high` in `todo-cal/` → exit 1, `4 vulnerabilities found` / `Severity: 1 moderate \| 3 high`. sharp `<0.35.5` GHSA-wq5f-xc86-pv6w (path `.>sharp`); happy-dom GHSA-834v-8h66-3h79 and GHSA-c8p4-j97h-3vg8 (path `.>@payloadcms/richtext-lexical>@lexical/headless>happy-dom`). Full log: `harden-pipeline/evidence/step0-pnpm-audit.txt`, sha256 `ccc5128e4d52fd55bdee8b406b436c6a88b5ed9129bb3a85ac69970b9e50ebf8`. |
| B8 | A password change needs no current password | still true | `todo-cal/src/collections/usersHooks.ts:56` only validates the new password's format (`Object.hasOwn(data, 'password')` → `validatePassword`); no check of a current password. `Users.access.update = ownAccount` (`src/collections/Users.ts`). |
| B9 | A password change signs out every other session | still true, and it is what F5 asks for | Payload 3.94.2 `node_modules/payload/dist/collections/operations/utilities/update.js:312-316`: on a password change with `useSessions` (default `true`, `collections/config/defaults.js:144`) it keeps only the caller's current session id and drops the rest. F5's criterion "ends other sessions and keeps the current one" may already hold. [Likely] from reading the code; not run. Part C should test it rather than build it. |
| B10 | There's no recovery path | still true | `usersHooks.ts:12` throws `Forbidden` for `forgotPassword` and `resetPassword`. |
| B11 | No `serverURL` / `csrf` is set | still true | `todo-cal/src/payload.config.ts` has neither key (`grep -n "serverURL\|csrf" src` → no match). |
| B12 | GraphQL obeys the access rules but has no tests | still true (no tests); "obeys" not re-checked | `grep -rli graphql todo-cal/tests` → no match. Routes exist: `src/app/(payload)/api/graphql/route.ts`, `graphql-playground/route.ts`. That GraphQL obeys the rules is not re-tested here; W2 does it. |

## Starting assumptions in W1 to W10

| # | Assumption | Status | Proof |
|---|---|---|---|
| A1 | No CODEOWNERS (W1.2) | still true | `find . -name CODEOWNERS -not -path '*/node_modules/*'` from the repo root → no output. `.github/` holds only `workflows/`. |
| A2 | No `harden-guard` job (W1.1) | still true | `.github/workflows/orchestrator-sim-claudex.yml` has two jobs: `harness`, `app`. |
| A3 | The CI workflow would see a `.github/**` change (V2) | **changed: it would not** | The workflow's `pull_request.paths` are only `orchestrator-sim-claudex/**` and `.github/workflows/orchestrator-sim-claudex.yml` (lines 6-8). A PR that changes only another `.github/` file (for example `CODEOWNERS`) never starts the guard. W1 must add `.github/**` to the path filter. |
| A4 | No branch protection [C28] (V3) | still true | See B4: 404 "Branch not protected", rulesets `[]`. |
| A5 | "A PR authored by the agent identity" can be told apart (W1.1) | **changed: it can't today** | The agent's GitHub identity in this session is the owner's (`gh api user` → `yogex`), and #54, #55 were merged by `yogex`. A guard keyed on the PR author would either fail every owner PR that touches `harness/`, `project/` or `.github/` (including the Part A PR itself) or never fire. See "Questions for the owner". |
| A6 | `forge.sh` merges harden PRs (W1.4) | already done (half) | `harness/scripts/forge.sh:30-31` already refuses `merge` on a PR labelled `harden` (exit 4) and fails closed when labels can't be read (`:27-28`, commit `66eeed6`). Self-test covers it (`selftest.sh:91-95`; run today: `selftest: 43 passed, 0 failed`). Still missing: the bot identity. |
| A7 | `forge.sh` can call GitHub in this session | changed | `gh auth status` → exit 1 here, so `forge.sh` takes its request-file path (`forge.sh:38-41`). Separately, `gh pr view/create/merge` use GraphQL, which this session refuses (`gh issue view 56` → `HTTP 403: GitHub GraphQL is not available`). The orchestrator carries out requests with `gh api` (REST), as in the claudex run. |
| A8 | Keywords decide HARDEN (W9.7) | still true | `harness/scripts/brief.sh:39-41` turns HARDEN on for any `harden.keywords` whole-word match; list in `project/claudex.json` `harden.keywords` (43 words). |
| A9 | HARDEN review prompt exists to replace (W6.1) | still true | `ship.yaml` `review` and `review-2` nodes add `$brief.output.harden_review` (`:149`, `:197`), text from `brief.sh`. |
| A10 | HARDEN verdict in `ship.yaml` is model-driven (W7) | still true | `ship.yaml:226`: `handoff = error ? "stop" : pass ? "ready" : harden ? "draft" : "stop"`, where `pass` is the review verdict. No check, probe or scanner input. |
| A11 | `design.yaml` has a `specify` node to put `threat-model` after (W4) | still true | `harness/archon/templates/design.yaml` nodes: brief, specify, clarify-ask, clarify-rate, clarify-triage, clarify-answer, clarify-parked, clarify-apply, plan, spec-commit, spec-approval, spec-rejected, checkpoint. |
| A12 | `harness/scripts/secret-guard.sh filter` exists (proof standard) | still true | `secret-guard.sh` usage: `mask\|filter\|scan`. |
| A13 | `harness/scripts/selftest.sh` exists to extend (V4, V27) | still true | 105 lines; today `selftest: 43 passed, 0 failed`. |
| A14 | `Media.access.create` is closed on master (V7 reopens it on a scratch branch) | still true | `todo-cal/src/collections/Media.ts:7` `create: () => false`. |
| A15 | Internal collections for the matrix: `payload-locked-documents`, `payload-preferences`, `payload-kv` "and any other with endpoints" (W2) | changed (one more) | Latest migration snapshot tables (`src/migrations/20261130_141502_todo_owner.json`): `media, payload_kv, payload_locked_documents, payload_preferences, payload_migrations, todos, users, users_sessions`. So `payload-migrations` is also in scope. The generator reads the config at test time, so it picks these up either way. |
| A16 | `PAYLOAD_SECRET` has a fallback to change (S5) | still true | `payload.config.ts:24` `secret: process.env.PAYLOAD_SECRET \|\| ''`. |
| A17 | H1 to H10 exist (W4, W6) | still true | `harness/hardening/CHECKLIST.md:9-18`. |
| A18 | The engine opens PRs into `master` (setup rules) | **changed** | `project/claudex.json:4-5` `base_branch: "simulation/claudex"`, `branch_prefix: "simulation/claudex-"`. For Part B and C to target `master` with `claudex-harden-*` branches, these two values change. |
| A19 | `harness/hardening/crypto.md`, `project/crypto-libs.json`, `harness/risk/`, `claudex-risk` exist | still true (none exist) | `find harness project -type f` shows none of them. |

## What #54's later commits added that #56 doesn't mention

All on master; none conflict with #56.

| Commit | Added | Proof |
|---|---|---|
| `66eeed6` | `forge.sh merge` fails closed when it can't read labels | `forge.sh:27-28` |
| `5ae2541`, `ca1c52f` | Keyword matching skips HTML comments and the "Out of scope" section's first paragraph and list items; "shared with"/"shared by" added | `brief.sh:30-38`, `project/claudex.json` |
| `86acb2b` | A HARDEN review that doesn't approve opens a **draft** PR with findings (`handoff: draft`), state `pr-draft` | `ship.yaml:226`, `:271-280`, `:315-320` |
| `86acb2b` | Ship refuses to start without `postbuild`; test and test-config edits since `postbuild` listed on the PR; push fails if anything but `state/` changed after the reviewed head | `CONTRACTS.md` "Ship verdict" and "HARDEN" |
| `86acb2b` | `brief.sh` refuses a HARDEN brief that isn't `TIER high`; state-file write failures stop the run | `brief.sh:42-50` |
| `86acb2b` | A re-ship updates the open PR (body, label, draft state) instead of opening a second | `forge.sh:15-22` |

Effect on #56: W7's deterministic verdict replaces the `draft` branch of `handoff`. A HARDEN run that fails the verdict should still open a draft PR so the owner sees the evidence, never a ready one. I'll keep that.

## Environment facts that change how the work runs

| # | Fact | Proof | Plan |
|---|---|---|---|
| E1 | `semgrep.dev` is blocked, so the `p/typescript` and `p/nextjs` registry packs can't be fetched here | `curl https://semgrep.dev` → `000`; agent proxy: `semgrep.dev:443 — connect_rejected, HTTP 403` | CI (GitHub runners) fetches the packs. Locally, see question 3. |
| E2 | No Docker daemon here, so a local ZAP container can't run | `docker info` → `failed to connect to the docker API at unix:///var/run/docker.sock` | Run the ZAP baseline in CI against the production build on the runner (localhost there). Try starting `dockerd` locally in W3; record either way. |
| E3 | Repo is public | `gh api repos/yogex/lab --jq .visibility` → `public` | Don't vendor third-party rule packs whose licence limits redistribution. |

## Scope adjustments (no owner input needed)

- **W1.1:** add `.github/**` to the workflow's path filter so the guard runs on any `.github/` change (A3).
- **W1.4:** the harden-label refusal already exists (A6). W1.4 adds only the bot identity (`CLAUDEX_BOT_TOKEN` / a configured login) and the "no bot + harden label → refuse" self-test cases for V4.
- **W2:** include `payload-migrations` in the matrix (A15).
- **Part B and C:** set `project/claudex.json` `base_branch` to `master` and `branch_prefix` to `claudex-harden-` (A18), in the Part A PR.
- **W3 Semgrep / ZAP:** CI runs both; locally as far as E1 and E2 allow, recorded as substitutes.
- **W7:** a failed verdict still opens a **draft** PR (keeps #54's behaviour), never a ready one.
- **Part C:** test "password change keeps the current session" first; it may already hold (B9).

## Questions for the owner (blocking W1)

1. **How does `harden-guard` tell an agent PR from yours, while the agent uses your login?** (A5) My recommendation: the guard treats a PR as the agent's when **either** its author equals the repo variable `CLAUDEX_AGENT_LOGIN` (set once the bot from OWNER-SETUP.md exists) **or** its head branch starts with the engine's prefix (`claudex-harden-` from A18; Codex has no network, so only harness code names and pushes branches). V1/V2 red runs then use scratch branches with that prefix. Risk: until the bot and branch protection exist, anything holding your token can push from a branch with another name and skip the guard. That's the gap V3 closes; the guard alone can't.
2. **Confirm `project/claudex.json` may change `base_branch` to `master` and `branch_prefix` to `claudex-harden-`** (A18). Both are engine settings, not owner-approved inputs, so I'll go ahead unless you say no.
3. **Semgrep locally (E1):** allow `semgrep.dev` in the `lab` environment, or accept CI-only Semgrep (local check skipped and recorded as a substitute)? Recommendation: allow `semgrep.dev`, because V10 and S5/S6/S11 need Semgrep inside the engine's local checks, not only in CI.

## Owner answers (2026-12-03)

1. Agent PRs are tagged with the label `bengine`; the mechanism must be generic, not tied to this repo. Done in W1: `guard.agent_label` in the config, `guard.sh` in `harness/`.
2. Yes: `base_branch: master`, `branch_prefix: claudex-harden-` (done in W1).
3. Asked for an explanation; given in chat. Then "Allow semgrep": semgrep.dev added to the `lab` allowlist (P19).
4. `expected.json` (W2, V5): "Approve" (2026-12-03). All four decisions accepted as recorded: locked session keeps access, public sign-up, public media read, preferences REST delete returns 500. Locked access and the 500 are candidate fixes for F5.
5. (2026-12-03, during W4) Harness changes must be generic, not for the claudex simulation: the owner plans to extract `harness/` into its own repository. Applied: project specifics go in config (`harness/README.md` rule). W4's threat-model actors and entry points moved to `harden.threat_model`.
6. (2026-12-04) #59 merged to master; #60 merged into `claudex-harden-w1` after that, so W2 missed master. Owner chose A: #65 retargeted to `master` and carries W2 + W3.
7. (2026-12-12) Asked "What's open?", then about the risk of abandoning the F9 run, then: "Yes, abandon it and keep the files as evidence. Do hardening on empush orchestrator." Done: run 65f5aa1e abandoned; files in `evidence/f9-design-run-65f5aa1e/` (PR #73); V13 is open until empush.
8. (2026-12-12) Scope: "Finish #56, prove on empush". W5 to W10 are built in `claudex-harness/harness/` (the source since PR #72) and re-pinned into `orchestrator-sim-claudex/harness/`; the V rows that need live runs are recorded on empush features. Base: wait for empush PR #1 (adoption, another session) to merge before branching there.
9. (2026-12-13) Asked "before we start i want to ensure that the harden is for empush not lab's claudex". Offered a scope plan; answer: "yes, go with that scope plan". Plan: (a) W6 to W10 are built generic in `claudex-harness/`; (b) Part B's seeded bugs run on an unmerged empush scratch branch, not lab's `claudex-harden-seeded`; (c) Part C is one real empush feature, not lab's F5; (d) V3 (branch protection on yogex/lab) and V9 (lab's dependency audit) are marked out of scope for lab, not passed; (e) V28 calibration briefs are written generic with empush examples. Part C still needs the owner's separate go-ahead.

## Findings from empush (peer session "Claudex to empush MVP", 2026-12-12)

Peer data, not owner decisions. Split agreed: this session owns `claudex-harness/`; that session only re-pins empush with `install.sh` in owner PRs.

- V15 caveat: an audit can pass because the user's Codex default happens to match. Fixed in #74 (W5-5): the audit also requires the project file.
- Verifier: review claims citing test names without paths were all "unverified", yet the handoff was ready. Candidate for W7: require `path::test` evidence; all-unverified becomes a draft reason.
- Forge: GraphQL is refused in cloud sessions, so `gh pr create` and `gh pr view` fail; the tests-first gate (V13) and the merge confirmation depend on `gh pr view`. Candidate: REST (`gh api repos/.../pulls`) throughout.
- `metrics.py` counts Codex cost as 0 (unknown).
- Labels `claudex` and `bengine` don't exist in a fresh repo; the guard keys on `bengine`. Candidate: install, doctor or feature start checks or creates them.
- Starter `guard.protected` lacks `/.claude/**`, so an agent PR could widen its own permissions.
- A plan put tests in a folder no configured check runs. Candidate: flag uncovered test folders at plan time.
- `run.sh` execs archon, so a watcher keyed on `run.sh` loses the process.

