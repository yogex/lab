# Design: an SDLC orchestrator with Claude Code and Codex

Status: design, not yet built or tested. Written 2026-11-29 from the evidence of the Claude run (`../orchestrator-sim-claude/`) and the two blocked Codex preflights (branches `simulation/codex-blocked` and `simulation/codex`).

Confidence tags: [Certain] verified in this repo; [Likely] strong inference; [Guessing] untested. Numbers come from the Claude run's Archon history (`../orchestrator-sim-claude/eval/history.json`) unless marked otherwise.

## 1. The split

Claude Code designs, decides and orchestrates. Codex CLI does the work that burns the most tokens. Archon runs the workflow, the gates, the bash checks and the worktrees.

| Step | Who | Why |
|---|---|---|
| Shape the feature (daytime, with you) | Claude Code + Superpowers `brainstorming`, interactive | You are there to answer. Output is a GitHub issue or a markdown spec. See section 4. |
| Spec (what to build) and clarify questions | Claude | High leverage and small. Spec writing plus clarify cost 12% of the Claude run's metered agent cost. The clarify questions were the most useful human touchpoint (F4 got 5 security questions). |
| Implementation plan | Claude | It is the design. A precise plan makes the cheaper executor reliable. See section 4 for the option to move it to Codex. |
| Implement (task loop) | Codex | The largest single cost: 40% of metered cost and 53–69% of active minutes per feature. |
| Fix rounds after failed checks | Codex | Same context as implement. Uses the debugging skill. |
| Address review findings | Codex | Same. |
| Review | Claude, fresh context, no tools | A different model family from the builder catches different mistakes. [Likely] Cheap: under 1.5 min per review in the Claude run. |
| Gates (simulated human), harness fixes, PR and merge, report | Claude orchestrator session | Judgement and GitHub access. Never product code. |
| Final independent verifier | Codex, fresh `codex exec` | The report is written by Claude, so a Codex verifier is independent of the author. |

Hard rule: the orchestrator writes no product code, specs-by-hand or reviews. Each time it has to, that's counted (`orchestrator_steps_that_wrote_product_code`), because the count is the main proof that the split works.

## 2. Where the money went in the Claude run

Archon metered $25.29 of agent cost across the build, ship and CI-fix runs [Certain]. By node:

| Node | Cost (USD) | Share |
|---|---|---|
| implement | 10.02 | 39.6% |
| review + review-2 | 4.51 | 17.9% |
| plan | 3.55 | 14.0% |
| tasks | 3.37 | 13.3% |
| specify | 1.57 | 6.2% |
| clarify (ask + apply) | 1.53 | 6.0% |
| address + ci-fix | 0.73 | 2.9% |

Two things follow:

- Moving only implement and fix work to Codex shifts about 43% of the metered cost [Certain, from the table]. That is the floor of the saving, not the whole of it.
- The orchestrating session itself was not metered by Archon. Its cost is unknown, and over a multi-hour run it may be larger than all the nodes together [Guessing]. So keeping the orchestrator thin is the second big lever (section 5).

## 3. Architecture

```
            ┌───────────────────── Claude Code session (orchestrator) ─────────────────────┐
            │ reads CHECKPOINT.md → starts Archon runs → answers gates → PR/merge via forge │
            └───────────────┬──────────────────────────────────────────────────────────────┘
                            │ archon workflow run / approve / resume  (small JSON in, small JSON out)
   ┌────────────────────────▼────────────────────────────────────────────────────────────────┐
   │ Archon                                                                                   │
   │  claudex-design   specify → clarify-ask → [gate] → clarify-apply → plan → [spec gate]    │  provider: claude
   │  claudex-build    implement loop (until plan checkboxes done, or a gap file) → [gap gate]│  provider: codex
   │  claudex-ship     checks → fix loop ≤2 (codex) → review pack → review (claude, no tools)  │  mixed, or split
   │                   → address ≤1 (codex) → recheck → re-review → push → [PR gate] → [merge] │
   │  claudex-cifix    CI log → fix (codex) → local checks → re-review                        │
   │  claudex-eval     build app → journeys → Lighthouse → read run history → scorecard       │
   └──────────────────────────────────────────────────────────────────────────────────────────┘
   Each workflow commits CHECKPOINT.md in its last node. Each is safe to re-run.
```

Why four workflows instead of one: in the Claude run, a single bug late in the build workflow cancelled 16.6 minutes of good work (F1, run `1e299a9e`), and the fix was to split out `bengine-ship` [Certain]. Small phases mean a failure costs one phase. The orchestrator chains them using the checkpoint.

**Per-node provider.** If Archon lets each node pick its provider, `claudex-ship` stays one workflow. If not, it splits into `ship-fix` (codex) and `ship-review` (claude) and the orchestrator chains them. Preflight decides which [Guessing: I have not confirmed per-node `provider:` in Archon v0.17.1].

## 3a. A harness you can lift into another repo

The harness is built as a product-agnostic kit from day one. The todo app is only its first user.

**Layout:**

```
orchestrator-sim-claudex/
  harness/                  # reusable: knows nothing about the todo app
    archon/workflows/       # claudex-design, -build, -ship, -cifix, -eval
    scripts/                # checks runner, review pack, forge, checkpoint, gap, impact, triage, brief, secret guard
    prompts/                # one file per node, with {placeholders} filled from config
    templates/              # claudex.yaml, AGENTS.md, constitution, issue template, CI workflow
    vendor/                 # Spec Kit and Superpowers at pinned versions, with licences
    adapters/               # forge (gh | request file), scheduler (session wake-up | systemd timer)
    fixture/                # a tiny Node project with one unit test and one Playwright test
    bootstrap.sh            # installs the tools the harness needs, pinned
    install.sh              # copies the harness into a target repo and writes starter config
    CONTRACTS.md            # the file formats below, versioned
    VERSION
  project/                  # this repo's use of the harness
    claudex.yaml            # everything project-specific
    hooks/                  # project steps the harness calls (e.g. generate PAYLOAD_SECRET)
  todo-cal/                 # the app
```

**One config file.** Everything that differs between projects lives in `project/claudex.yaml`, and the harness reads it:

- app folder, package manager, Node version
- check commands: install, typecheck, lint, unit, e2e; browsers and the repeat count for changed specs
- base branch, labels, deliverable folder, CI provider
- risk tiers, High-impact keywords, model and effort per step, gap thresholds, fix-round limits
- secrets the project generates (names only), so the secret guard knows what to mask
- hooks: `pre-checks`, `post-build`, `eval-journeys`

**Contracts.** These file formats are the harness's interface, documented in `CONTRACTS.md` with a version number: `checks.json`, the review verdict, the gap file, `decisions.md`, `CHECKPOINT.md`, `METRICS.json`, the brief. A project can replace a hook as long as it writes the same format.

**Rules that keep it reusable:**

1. No product names, paths or commands inside `harness/`. A CI check greps `harness/` for the app's names (`todo`, `payload`, `todo-cal`, `calendar`) and fails if it finds any.
2. The harness's own CI runs the F0 smoke against `harness/fixture/`, not against the todo app. If the smoke passes on the fixture, the harness is not secretly depending on this product.
3. Stack-specific steps (Payload secrets, Playwright projects, migrations) are project hooks, not harness code.
4. Install is a copy with a version stamp: `install.sh <target-repo>` copies `harness/` in, writes a starter `claudex.yaml`, `AGENTS.md`, constitution, issue template and CI workflow, and records `VERSION`. Upgrading is re-running it. Later, once it settles, the harness moves to its own repository and the copy becomes a pinned release. [Judgement: a copy is simpler to start with than a submodule or package.]
5. Environment setup splits the same way: `harness/bootstrap.sh` installs Archon, Codex, Spec Kit, Superpowers, Gitleaks and bubblewrap; the project's config names its Node version and browsers, which a project hook installs.

**What stays project-specific:** the app, its features and issues, the eval journeys, the report and readout. The eval engine's generic part (reading Archon history, computing metrics, writing the scorecard) is harness; the journeys it runs are a project hook.

## 4. Spec Kit, Superpowers or both

The full evaluation is in [SKILLS-EVAL.md](SKILLS-EVAL.md). The decision:

- **Shaping (daytime, before the engine):** Superpowers `brainstorming` in an interactive Claude Code session with you. It reads the code first, asks why, lays out options and ends with acceptance criteria. You save the result as either a GitHub issue or a markdown spec at `specs/briefs/<slug>.md`. The engine takes either: its first node reads the issue body or the file into `brief.md`. It never runs unattended, because it waits for a person.
- **Spec (what):** Spec Kit `specify` and `clarify`, run by Claude. Proven in the Claude run, including the three-node clarify (ask → gate → apply) needed because a headless node can't ask questions.
- **Plan (how):** Superpowers `writing-plans`, run by Claude. It replaces Spec Kit `plan` + `tasks` (27% of metered cost in the Claude run). Its plans name exact files, interfaces and tests, and include a "Review Focus" list of likely failure modes. That suits a separate executor with no context better than Spec Kit's task list (F4's `tasks.md` had 50 tasks, too long to approve on a phone).
- **Execution discipline:** Superpowers `test-driven-development` and `verification-before-completion` in Codex's implement prompt; `systematic-debugging` in fix rounds; the reviewer template from `requesting-code-review` merged into the review prompt.
- **Not used:** Superpowers `subagent-driven-development`, `executing-plans`, `using-git-worktrees`, `finishing-a-development-branch`, and `brainstorming` inside the engine. The first four orchestrate inside one agent session, which is Archon's job here. Running both would double the orchestration and the token spend.
- **Constitution:** keep Spec Kit's constitution as the one place for project rules; `AGENTS.md` points to it.

Both are vendored into the repo at a pinned commit, and every node reads skills by path. That avoids per-tool plugin installs (Spec Kit's install failed in the Codex run because Git could not clone `github/spec-kit`) and keeps Claude and Codex reading the same text.

Decision point after F2: if the Spec Kit spec plus the Superpowers plan duplicate each other, consider dropping Spec Kit `specify`. Keep clarify as the engine's safety net for anything the brief left open. Measure it, don't guess.

**Later, not in the first version:** an adversarial review and hardening stage before anything reaches `master` (two blind reviewers from different model families, a failing test required per finding, mutation testing, a stability gate). Kept out to start simple.

**Next cost lever, not on by default:** Codex writes the plan and Claude reviews it at the spec gate. Up to 27% of metered cost moves to Codex, at the risk that the design leaves Claude's hands. Try it on one normal-tier feature after F2.

## 5. Cost controls

| Lever | How | Confidence |
|---|---|---|
| Codex does implement and fix | Section 1 | [Certain] it moves ~43% of the metered cost; what it saves depends on Codex pricing, which I have not checked |
| Thin orchestrator | It never reads diffs or full logs. Archon nodes return small JSON (`checks.json`, review verdict, clarify questions). The orchestrator reads only those and `CHECKPOINT.md`. | [Likely] the biggest unmetered saving |
| One plan step | Superpowers `writing-plans` replaces Spec Kit `plan` + `tasks` | [Guessing] how much it saves; measure |
| Clarify by tier | Skip clarify for low-risk features when the issue has full acceptance criteria | [Guessing] |
| Reviewer pack inlined | No file tools: the pack (issue, spec, diff, check results, test-edit list) goes in the prompt. Cheaper than letting it browse, and it enforces the boundary. | [Likely] |
| Model per step | Opus only where judgement on risky work pays; Sonnet for routine design, review and orchestration; Haiku for classification and triage. See section 5a. | [Likely] direction; the split must be measured |
| Budget caps | `maxBudgetUsd` on Claude nodes; a token or time cap on Codex nodes | [Likely] for Claude nodes; Codex cap method unknown |
| Caches | pnpm store and Playwright browsers installed once by the bootstrap script, not per worktree | [Likely] saves wall time, not tokens |
| Login type | Laptop: Codex with a ChatGPT plan login (flat price). Cloud: API key (pay per token, no rotation problem). | [Likely] |

## 5a. Which Claude model for which step

Prices per million tokens, input / output, from the Claude API reference bundled with Claude Code (cached 2026-11-03) [Certain as of that date; check before relying on them]:

| Model | ID | Input | Output | Relative to Opus |
|---|---|---|---|---|
| Opus 5.5 | `claude-opus-5-5` | $4.00 | $20.00 | 1× |
| Sonnet 5.5 | `claude-sonnet-5-5` | $2.00 | $10.00 | ½ |
| Haiku 5.5 | `claude-haiku-5-5` | $0.10 | $0.50 | 1/40 (prompts up to 100K tokens; $0.50 / $2.50 above) |

I don't know which model the Claude run used: its records don't name one. So the $25.29 can't be split by model, and every saving below is relative, not measured.

| Step | Model | Effort | Why |
|---|---|---|---|
| Orchestrator session (chains runs, answers Low and Medium gates, opens PRs) | Sonnet 5.5 | medium | Routing and short decisions on small JSON. Spawns an Opus subagent only for harness debugging. |
| Harness debugging (a workflow bug, a CI-only failure that isn't app code) | Opus 5.5 | high | The Claude run's costliest mistakes were harness bugs, not app bugs. |
| Spec + clarify questions, normal tier | Sonnet 5.5 | medium | Requirements are in the issue. |
| Spec + clarify questions, high tier (sign-in, data access) | Opus 5.5 | high | F4's 5 security questions came from this step. Missing one is expensive. |
| Plan, normal tier | Sonnet 5.5 | high | The plan is what Codex follows. Worth a higher effort on the cheaper model. |
| Plan, high tier | Opus 5.5 | high | Same reason as the high-tier spec. |
| Review, normal tier | Sonnet 5.5 | high | A different family from Codex already adds the independent view. |
| Review, high tier | Opus 5.5 | high | It approves work that can't be merged by the engine anyway, but the human relies on it. |
| Report, claim ledger, readout | Sonnet 5.5 | medium | Writing from evidence files. |
| **Triage and classification** | Haiku 5.5 | low | See below. |
| Implement, fix rounds, address review (Codex) | `gpt-6.2-sol` | medium; high for high-tier features | Codex's default model. Archon passes `model` and `effort` per node (dry run, `evidence/dry-run-2026-11-29.md`). |

**Haiku jobs.** Each takes a small input, returns a fixed JSON shape, and runs often:

- **Gate impact rating** (Low / Medium / High) for each clarify question and gate. Haiku may raise a rating but never lower it. A keyword rule runs first (sign-in, session, password, token, secret, delete, migration, owner, access, `/admin`) and forces High whatever Haiku says. Anything Haiku marks uncertain becomes one level higher. This is the one place a wrong answer is dangerous: a High rated Low would be answered by the orchestrator instead of parked.
- **CI and check failure triage**: reads a failing log tail and returns `{check, failing_tests, kind: app | test | flaky | infra, first_error_line}`. The Codex fix round gets this instead of the full log; the orchestrator reads only this.
- **Status digest for the orchestrator**: turns `checks.json`, the review verdict and the Archon run status into five lines. This keeps the Sonnet session's context small (section 5, thin orchestrator).
- **Issue tier check**: flags an issue whose text touches the High keywords but is labelled normal tier. The orchestrator decides; Haiku only flags.
- **Review finding sort**: dedupes and buckets findings by severity before the address round.

**Rules for changing a model:**

1. Cost is judged per completed feature, not per call. A cheaper spec that causes an extra fix round or review round isn't cheaper.
2. Before adding a third model to a step, try the stronger model at lower effort. On current models that is often as good, and caches are per model, so switching models mid-run loses cache reuse. (Both points are from the bundled API reference.)
3. Escalation, not downgrade, on failure: if a Sonnet step's output is rejected at a gate or causes a second fix round, re-run that step on Opus and record it.
4. Every node logs model, effort, input and output tokens, so the F2 decision point can compare.

Whether Archon v0.17.1 accepts a model per node for the claude provider is not confirmed [Guessing]. Preflight tests it. If it can't, the fallback is one workflow per model, the same as the per-provider fallback in section 3.

## 6. Reliability: lessons turned into rules

Each row comes from a failure in the Claude or Codex runs.

| # | What went wrong | Rule in this design |
|---|---|---|
| R1 | Codex login broke twice: "access token could not be refreshed". A ChatGPT refresh token is single-use, so a copied `auth.json` dies when another copy refreshes. [Likely] | Cloud: API key through the environment's credential store. Laptop: log in on that machine only. Never copy `auth.json`. Set `CODEX_HOME` to a writable folder. |
| R2 | Codex's sandbox made its own state folder read-only, and blocked network. | Codex runs with `--sandbox workspace-write` inside the worktree. All installs and network steps happen in Archon bash nodes, never inside Codex. |
| R3 | Three of my own workflow bugs each cost a cancelled run or a false finding (missing `mkdir`, node-id namespacing, migrations left out of the review diff). | Harness smoke test before features: a tiny feature "F0" through every workflow, plus a forced check failure and a forced review rejection. Harness changes run it in CI. |
| R4 | Usage limit stopped the run for 3h32m with no checkpoint written. | The last node of every workflow commits `CHECKPOINT.md` (done, next, exact resume commands). The orchestrator schedules a wake-up at the reset time. |
| R5 | WebKit ran only in CI, so a CI-only failure cost 18.5 min. | The bootstrap script installs WebKit's system libraries. Local checks run `phone-webkit`. If it still can't run, it's a recorded substitute, not a silent gap. |
| R6 | A flaky test passed one CI run and failed the next. | New or changed e2e specs run with `--repeat-each=3` locally and in CI. |
| R7 | A generated `PAYLOAD_SECRET` was printed in three public CI logs. | `::add-mask::` before first use, plus a CI step that greps its own log output for every generated secret and fails if found. |
| R8 | The reviewer's file boundary was only a prompt instruction, and it did not rule on a fix round's test edit. | Pack inlined, no tools. The pack lists every test file a fix round changed, and the verdict schema requires a ruling on each. |
| R9 | Archon read workflow definitions from `origin/<base>`, and `--workflow-source` did not cover scripts outside `.archon/`, so an eval used stale scripts. | All harness scripts live under `.archon/scripts/`. Every run passes `--workflow-source`. |
| R10 | Archon `postCreate` with `pnpm install` failed to tear down its process group. | No `postCreate`. The checks script installs with a frozen lockfile. |
| R11 | `gh` was unauthenticated in the cloud, so Archon bash nodes could not open PRs. | A forge adapter (section 7). |
| R12 | `create-payload-app` needed a TTY and hung for 600 s. | Scaffold once from a pinned template with explicit `--db` flags and stdin from `/dev/null`. |
| R13 | The preflight was so strict that substitutes counted as failures. | Preflight lists allowed substitutes, as in the merged Codex brief. |

## 7. Cloud now, laptop later

One bootstrap script installs everything, pinned, in both places. The differences are isolated behind three small adapters.

| Concern | Claude Code cloud | Laptop (WSL2 Linux) |
|---|---|---|
| Orchestrator | Claude Code cloud session | Claude Code CLI in WSL |
| Install | Environment setup script runs `bootstrap.sh` | Run `bootstrap.sh` once |
| Codex login | API key in the environment's credential store, injected by the proxy | `codex login` on that machine (ChatGPT plan or API key) |
| GitHub writes (forge adapter) | `gh` not authenticated. Bash node writes a request file; the PR/merge gate is answered by the orchestrator with the GitHub connector. | `gh auth login`. Bash node calls `gh` directly. |
| Network | Proxy with allowlist; some hosts need adding (Playwright CDN, Archon release assets, `api.openai.com`) [Guessing exact hosts] | Open |
| Wake-up after usage limit (scheduler adapter) | Scheduled message back into the session | `cron` or a systemd timer in WSL (needs `systemd=true` in `/etc/wsl.conf`) [Likely] |
| Browsers | WebKit libraries may be missing; fallback CI-only | `npx playwright install --with-deps` |
| State that must survive | Git only: the container is reclaimed | Git, plus Archon's SQLite history at `~/.archon/archon.db` |
| Sleep and power | Not an issue | Laptop sleep stops the run. Keep it on mains with sleep off. |

The forge adapter is one script, `.archon/scripts/forge.sh`, with `pr-create`, `pr-checks`, `merge` and `issue-create`. It picks `gh` when `gh auth status` passes, and otherwise writes `forge-request.json` and pauses at a gate. The workflows don't change between environments.

## 8. Gates and the simulated human

Use the impact rule the Claude run proposed after its verification (C59):

- **Low** (wording, layout, ordering, defaults): the orchestrator answers and logs.
- **Medium** (user-facing behaviour, data model, the engine's own checks): answers with a reason, for later review.
- **High** (sign-in, sessions, access to data, secrets, hard to undo, or high-tier merge): parked in `decisions/PENDING.md`. That feature waits; others continue.

Rate by the question, not the feature tier.

## 8a. Gaps during build

A gap is a question the spec doesn't answer, found by Codex while building. Clarify catches gaps before the build; this rule covers the ones it missed.

**1. Codex stops and asks.** It stops the implement loop and writes `specs/<feature>/gaps/G<n>.json`:

```json
{"question": "...",
 "options": [{"id": "a", "summary": "...", "tradeoff": "..."},
             {"id": "b", "summary": "...", "tradeoff": "..."}],
 "recommendation": "a",
 "risk_if_wrong": "...",
 "size": "small | big"}
```

2 to 3 options. **Small** means a one-line answer closes it. **Big** means scope or behaviour is unclear. Codex does not guess past a gap. The build loop ends on the gap file and the workflow pauses at the gap gate.

**2. The orchestrator triages.** Impact comes from the keyword rule, then Haiku, which may only raise it (section 5a).

| Rating | What happens |
|---|---|
| Low | Accept the recommendation. Log it in `decisions/SIMULATED.md`. |
| Medium | The orchestrator decides. Log it with a reason. |
| High, or any big gap | Park it in `decisions/PENDING.md` with the options, recommendation, risk and trade-offs. That feature waits; the others continue. |

For Low and Medium, the orchestrator writes the decision to `specs/<feature>/decisions.md` and resumes the build. The spec stays exactly as approved at the spec gate.

`decisions.md` has one line per decision: the decision, its log ID in `decisions/SIMULATED.md` (`D<n>`) and the gap ID (`G<n>`). The reasoning stays in the log, so the two files don't repeat each other. Two rules:

- Where `decisions.md` conflicts with `spec.md`, `decisions.md` wins.
- A restart folds `decisions.md` into the new spec, then clears it.

The implement prompt, the review pack and the restart input all include it.

**3. You decide parked gaps.**

- **Small:** you reply with a choice. The orchestrator writes it to `decisions.md` and Codex resumes.
- **Big:** you shape it with Superpowers `brainstorming` as a follow-up, in the daytime, then pick a path:
  - **Narrow and ship:** the feature ships without the unclear part. The follow-up issue holds the rest.
  - **Restart:** the spec is updated, with `decisions.md` folded in and cleared, and spec and plan re-run (`claudex-design`, then `claudex-build`).

**4. Big gaps become tracked follow-ups.**

- Each one becomes a GitHub issue labelled `gap`, linked to the feature issue and its PR (through the forge adapter).
- The decision row names that issue number.
- The report lists open `gap` issues.
- A PR that went "narrow and ship" says so in its description, with the `gap` issue link.

**5. The orchestrator keeps the count.**

- Per feature it counts `gaps_at_clarify` (questions the clarify step raised) and `gaps_mid_build` (gap files Codex wrote). Both go in `CHECKPOINT.md` and `eval/METRICS.json`.
- It asks you for clearer briefs when any of these happens:
  - 2 or more mid-build gaps on one feature
  - any big gap
  - mid-build gaps on two features in a row

  These thresholds are a starting guess. Tune them after a few runs.
- It sends one message, not one per gap. The message lists the gaps, which part of the brief was thin, what to add to briefs from now on, and whether features not yet started should wait for revised briefs.
- Features already being built carry on.

## 9. What "it works" means

| Measure | Target |
|---|---|
| `orchestrator_steps_that_wrote_product_code` | 0 |
| Features issue → PR in one run with no harness failure | 3 of 4 (the Claude run managed 1 of 4) |
| Secrets in logs | 0 |
| Flaky tests merged | 0 |
| Resume after a forced interruption | works from `CHECKPOINT.md` alone |
| Metered cost per feature, Claude + Codex | reported side by side with the Claude run's, not claimed as a saving until measured |
| Laptop replay | the same commit runs F0 on WSL with only the adapters changed |
| Reuse | `install.sh` puts the harness into a second, empty repo and F0 passes there with only `claudex.yaml` written; the product-name grep finds nothing in `harness/` |
| Gaps Codex guessed past instead of asking | 0 (checked by the reviewer against `spec.md` and `decisions.md`) |
| `gaps_mid_build` per feature | reported; no target yet. A falling count across runs means briefs are getting clearer. |

## 10. Open questions

1. Does Archon v0.17.1 allow a provider per node? (Decides 3 vs 4 ship workflows.)
2. Does Archon record Codex token use or cost? The Codex preflight showed "unknown" totals. Fallback: parse `codex exec --json` usage events. [Guessing that they carry token counts]
3. What does Codex cost per feature at the chosen model? Not checked; no price is assumed here.
4. Does Archon accept `model:` and effort per claude node?
5. How often does the Haiku impact rating disagree with the keyword rule or with a later human review? Track it in `decisions/IMPACT.md`.
6. Can Codex take a hard tool restriction per node, the way Claude nodes take `allowed_tools`? Only matters if Codex is ever the reviewer.
