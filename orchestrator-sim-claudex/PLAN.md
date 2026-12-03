# Plan: build and run the Claude + Codex orchestrator

Implements [DESIGN.md](https://github.com/yogex/lab/blob/37ed54f/orchestrator-sim-claudex/DESIGN.md) (the design as it stood for the run; the current one is [harness/DESIGN.md](harness/DESIGN.md)), including the reusable harness in section 3a. Each phase ends with an exit check. Don't start a phase until the previous one passes. Everything lives under `orchestrator-sim-claudex/`, plus one path-filtered workflow at `.github/workflows/orchestrator-sim-claudex.yml`.

Integration branch: `simulation/claudex` (proposed; to be confirmed). `master` is never pushed to or merged into by the run.

## Phase 0: bootstrap and preflight

Goal: every tool installs from one script, at pinned versions, and every required capability is proven.

1. Write `bootstrap.sh`. It installs and pins:
   - Node and pnpm (Payload v3's minimum or newer)
   - Archon v0.17.1 release binary; source install with bun if the download is blocked. `ARCHON_TELEMETRY_DISABLED=1`.
   - Codex CLI (`@openai/codex`, pinned; 0.172.0 was current on npm on 2026-11-29)
   - Spec Kit (pinned release; from a release archive or package if `git clone` is blocked)
   - Superpowers, vendored into `vendor/superpowers/` at a pinned commit, with its licence
   - Playwright Chromium and WebKit with system libraries; Gitleaks via `curl -L`
   - It is idempotent and non-interactive (stdin from `/dev/null`).
2. Cloud: set it as the environment's setup script. Add an OpenAI API key through the credential store. Add network hosts only when a request is actually refused.
3. Preflight checks, recorded in `PREFLIGHT.md` (check | required | command | result | evidence):
   - `codex exec` returns a fixed string in a fresh process, with `CODEX_HOME` writable.
   - Archon doctor; one bash node; a CLI-answered gate.
   - One Archon prompt node on the claude provider and one on the codex provider.
   - **Per-node provider**: one workflow with a claude node then a codex node. Pass → single `claudex-ship`. Fail → split ship workflows.
   - Claude node with `allowed_tools: []` cannot read a file. (Reviewer boundary.)
   - **Per-node model**: three claude nodes on Opus 5.5, Sonnet 5.5 and Haiku 5.5 each report the model they ran on. Fail → one workflow per model.
   - Archon records cost or tokens for the codex node; if not, `codex exec --json` usage is parsed instead.
   - Forge adapter: `gh auth status`; else the request-file path with the GitHub connector.
   - Scratch Next.js + Payload + SQLite app: install, migrate, build, start, read a collection.
   - Playwright Chromium and WebKit headless; WebKit substitute is CI-only.
   - Gitleaks runs.
   - Archon discovery from inside the subfolder (`--folder`, `--cwd`).
   - Verifier prompt locked (commit SHA and sha256).
4. Use the substitute rules from the merged Codex brief. MODE B is not allowed: if Codex can't run nodes, it's NO-GO.

Exit: GO in `PREFLIGHT.md`, scratch folders removed, `CHECKPOINT.md` committed.

## Phase 1: harness

Goal: the workflows are correct before any real feature touches them, and they know nothing about the todo app. Build in the layout from DESIGN.md section 3a: reusable parts under `harness/`, this repo's settings in `project/claudex.yaml` and `project/hooks/`.

1. Write `AGENTS.md` (Codex reads it), `CLAUDE.md` containing `@AGENTS.md`, the Spec Kit constitution, the issue template, and the CI workflow.
2. Write `.archon/scripts/`:
   - `checks.sh`: frozen-lockfile install, typecheck, lint, unit tests, Playwright (desktop and phone, Chromium and WebKit), `--repeat-each=3` on changed specs, Gitleaks. Writes `checks.json`. In CI it prints failing logs.
   - `review-pack.sh`: issue, spec, `decisions.md`, plan, full diff including migrations, `checks.json`, and the list of test files changed by fix rounds.
   - `forge.sh`: `pr-create`, `pr-checks`, `merge`, `issue-create`, with the `gh` and request-file backends.
   - `checkpoint.sh`: writes and commits `CHECKPOINT.md`.
   - `brief.sh`: reads the input (an issue number or a `specs/briefs/*.md` path) into `brief.md`, so every later node has one format.
   - `secret-guard.sh`: masks generated secrets and fails CI if one shows in its own output.
   - `impact.sh`: keyword rule, then a Haiku node, returns Low/Medium/High per question. It can raise a rating, never lower one.
   - `triage.sh`: Haiku node that turns a failing log tail into `{check, failing_tests, kind, first_error_line}`.
   - `gap.sh`: validates a gap file, rates it with `impact.sh`, then either writes the decision line to `specs/<feature>/decisions.md` (Low, Medium) or writes the `decisions/PENDING.md` entry and, for a big gap, the `gap` issue request. Updates the gap counts in `CHECKPOINT.md`.
3. Write the workflows under `.archon/workflows/claudex/`: `design`, `build`, `ship` (or `ship-fix` + `ship-review`), `cifix`, `eval`. Each ends with `checkpoint.sh`. No `postCreate`.
4. Prompts: the Claude design nodes load Spec Kit `specify`/`clarify` and Superpowers `writing-plans` by path. The Codex nodes load TDD, verification and debugging. The implement prompt includes `decisions.md` and tells Codex to stop and write a gap file (DESIGN.md section 8a) when the spec doesn't answer something, never to guess past it. The review node gets the pack inline and the requesting-code-review template.
5. Set model and effort per node as in DESIGN.md section 5a.
6. **F0 smoke feature**: a one-line change (for example, a footer with the app version). Run it through every workflow four ways: clean; with a forced check failure; with a forced review rejection; with a forced gap (a brief that leaves one choice open), checked through to the spec decision and the resume. Then interrupt a run and resume from `CHECKPOINT.md`.
7. CI runs the F0 smoke against `harness/fixture/` on any change to `harness/`, plus the product-name grep over `harness/`.
8. Write `harness/CONTRACTS.md`, `harness/templates/` and `harness/install.sh`.

Exit: F0 passes all four paths and the resume, locally and in CI. Harness merged into the integration branch through a PR.

## Phase 2: features F1 to F4

Use the issue text from `../orchestrator-sim-claude/evidence/runs/f1.txt` to `f4.txt`, so the run can sit beside the Claude run. Label `sim:claudex`. In order, one branch and worktree each. No brainstorming here: the issues already exist and no one is awake.

For real features later, start with a daytime shaping session: Superpowers `brainstorming` with you in Claude Code, saved as a GitHub issue or `specs/briefs/<slug>.md`. Then hand it to the engine.

For each feature:

1. `claudex-design` → clarify gate → spec gate (orchestrator answers by impact rule; High parks).
2. `claudex-build` (Codex). If Codex writes a gap file, run `gap.sh`: Low and Medium are decided, written to `decisions.md` and the build resumes; High or big parks the feature and the next feature starts.
3. `claudex-ship`: checks, up to 2 Codex fix rounds, Claude review, up to 1 Codex address round, re-review, PR.
4. CI green and review approved → merge normal-tier PRs. F4 stays open with a test checklist.
5. A third failure labels the issue `blocked` and moves on.
6. Log every gate in `decisions/SIMULATED.md` with impact rating.
7. After each feature, check the gap thresholds (DESIGN.md section 8a). If one is hit, send one message asking for clearer briefs.

**Decision point after F2** (record the answer in `decisions/`):
- Did the Spec Kit spec and the Superpowers plan repeat each other? Compare their token counts and overlap.
- Should F3 try "Codex writes the plan, Claude reviews it"?
- Per node: model, effort, tokens, cost, and whether the step caused an extra fix or review round. Keep Sonnet where it held; move a step to Opus where it didn't. Check the Haiku impact ratings against the gate log.

Exit: F1–F3 merged or blocked with a reason; F4 PR open; `CHECKPOINT.md` current.

## Phase 3: eval and report

1. `claudex-eval`: build the integrated app, run journeys and Lighthouse, read Archon history, write `eval/SCORECARD.md` and `eval/METRICS.json`.
2. Metrics add, per node: provider, model, tokens, cost. Per run: `orchestrator_steps_that_wrote_product_code`. Per feature: `gaps_at_clarify`, `gaps_mid_build`, and how each gap was settled (accepted, decided, parked, narrowed, restarted). Orchestrator session cost is N/A unless the platform exposes it.
3. `SIMULATION-REPORT.md` with a claim ledger, as in the Claude run, plus a "Division of work" section and a list of open `gap` issues.
4. Verifier: a fresh `codex exec` with only `verification/VERIFIER_PROMPT.md`.
5. Screenshots script, readout page, cleanup, secret scan of tree and history.

Exit: report, findings and author's response committed; PR into `master` opened, not merged.

## Phase 4: laptop replay (WSL2)

1. Fresh WSL2 Ubuntu. Enable systemd in `/etc/wsl.conf`.
2. Clone, run `bootstrap.sh`, `gh auth login`, `codex login` on this machine only, `claude` login.
3. Run F0 smoke. The forge adapter should pick `gh`. The scheduler adapter should use a systemd timer.
4. Record differences in `evidence/laptop-replay.md`.

Exit: F0 passes on the laptop at the same commit with no workflow edits.

## Phase 5: reuse in another repo (after the sim)

Not part of the first run. The owner decided (2026-11-29) to do this after the sim completes, using its lessons: either in a second sim or when adopting the harness into another repo.

1. Create an empty scratch repository (or a scratch branch with an empty folder, if a new repository isn't allowed).
2. Run `harness/install.sh` into it. Write only its `claudex.yaml`.
3. Run F0 there, all four paths.
4. Record every edit the harness needed in `evidence/reuse.md`. Each one is a harness bug: fix it in `harness/` and re-run.
5. Delete the scratch repository or branch.

Exit: F0 passes in the second repo with no edits outside `claudex.yaml`.

## Risks

| Risk | Effect | Mitigation |
|---|---|---|
| Codex login fails again | NO-GO, by design | API key in cloud; single-machine login on laptop |
| No per-node provider in Archon | More workflows to chain | Split ship; already planned |
| Codex cost not recorded by Archon | Cost split can't be proven | Parse `codex exec --json`; else report N/A, not an estimate |
| Superpowers plan is longer than Spec Kit's | Higher Claude cost | F2 decision point; move plan to Codex |
| Usage limit on either provider | Pause | Checkpoint after every workflow; scheduled resume |
| Codex guesses past a gap instead of asking | A wrong behaviour ships quietly | Gap rule in the implement prompt; the reviewer checks behaviour the spec doesn't cover against `spec.md` and `decisions.md` |
| Orchestrator cost dominates | Saving smaller than hoped | Thin orchestrator; report its cost if the platform exposes it |
