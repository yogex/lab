# claudex harness: design

Status: describes the harness as built, at version 0.3.0 (master `86acb2b` plus branch `claudex-harness-install-and-design-doc`, 2026-12-03). It was used for one simulation in this repo (features F1 to F4, 2026-11-29 to 2026-11-30) and for the live HARDEN checks on PR #54. `install.sh` has been tested by installing into an empty scratch repo; no feature has been run in an installed copy yet.

The design written before the build is in git history at [`37ed54f`](https://github.com/yogex/lab/blob/37ed54f/orchestrator-sim-claudex/DESIGN.md). Where the build differs from it, this file says so in section 10. Evidence for the run is in `../SIMULATION-REPORT.md` and `../EVIDENCE.md` (claim IDs `C<n>`).

Confidence tags: [Certain] verified in this repo or a run; [Likely] strong inference; [Guessing] untested.

## 1. The split

Claude Code designs, decides and orchestrates. Codex CLI does the building, which uses the most tokens. Archon runs the workflows, gates and bash checks.

| Step | Who | Model (from config) |
|---|---|---|
| Shape a feature, with the owner, in the daytime | Claude Code, Superpowers `brainstorming`, interactive. Output: a GitHub issue or a markdown brief | Session model |
| Spec and clarify questions | Claude node, Spec Kit `specify` and `clarify` skills | Sonnet 5.5 normal tier, Opus 5.5 high tier |
| Plan | Claude node, Superpowers `writing-plans` (replaces Spec Kit `plan` and `tasks`) | Sonnet 5.5 / Opus 5.5 |
| Impact rating and failure triage | Claude node | Haiku 5.5 |
| Build (plan task loop), fix rounds, address review, CI fix | Codex node | `gpt-6.2-sol`, effort medium / high by tier |
| Review | Claude node, fresh context, no tools, the pack inlined in the prompt | Sonnet 5.5 / Opus 5.5 |
| Gates, PRs and merges (through the forge adapter), harness fixes, report | Claude Code orchestrator session | Session model |

Rule: the orchestrator writes no product code, specs or reviews. In the run it wrote none; it renamed one spec folder and logged decisions [C26].

Per-node provider and per-node model both work in Archon v0.17.1 [Certain, C3]. Archon ignores `effort` on loop nodes, so `bootstrap.sh` sets Codex's default effort to medium [Certain].

Cost in the run: Archon recorded $9.28 of Claude cost for F1 to F4. It records Codex tokens but not Codex cost, and it doesn't meter the orchestrator session [Certain]. So the cost per feature of the split isn't known yet.

## 2. Workflows

Templates are in `archon/templates/`. `scripts/render.sh` renders each one per tier (`normal`, `high`) into `.archon/workflows/claudex-<name>-<tier>.yaml`, filling models, effort and fix-round limits from the config. The rendered files aren't committed. `scripts/run.sh <workflow> <checkout> <brief-file>` renders, then runs Archon in place in that checkout.

```
claudex-design  brief → specify → clarify-ask → clarify-rate (Haiku + keyword rule)
                → [clarify gate: answer, or PARK] → clarify-apply → plan → commit → [spec gate] → checkpoint
claudex-build   brief → setup → implement loop (Codex, ≤8 rounds, stops on a gap file or no progress)
                → gap-detect → gap-rate → [gap gate] → gap-settle → checkpoint (built: records postbuild)
claudex-ship    brief (loads postbuild) → checks → triage (Haiku) → fix loop (Codex, ≤2) → review pack
                → review (Claude) → address (Codex, ≤1) → recheck → review pack 2 → review 2
                → verdict (ready | draft | stop) → push → PR → [PR gate: CI result]
                → normal: [merge gate] → checkpoint (merged | pr-open)
                → HARDEN: merge gate skipped → checkpoint-harden (pr-open | pr-draft)
claudex-cifix   brief + CI log → triage (Haiku) → fix (Codex) → local checks → push → [CI gate] → checkpoint
claudex-eval    build → journeys → Lighthouse → run history and CI history → scorecard → scorecard issue
```

Why separate workflows: a failure costs one phase, not the whole feature, and each one is safe to re-run. The orchestrator chains them using `state/<feature>.json`. A paused or crashed run resumes with `archon workflow resume` [Certain, C18].

Gates are Archon `wait` nodes. The orchestrator answers them (`run.sh approve <run-id> <text>`). A gate can wait for hours; nothing times out.

## 3. Layout

```
harness/                     reusable; no product names (CI checks)
  archon/templates/          design, build, ship, cifix, eval workflow templates
  scripts/                   see below
  hardening/CHECKLIST.md     H1 to H10, used by HARDEN features
  templates/                 claudex.json, AGENTS.md, issue template, ci.yml for new projects
  vendor/superpowers/        pinned Superpowers skills (MIT), read by path
  fixture/                   dependency-free Node project the harness tests itself on
  bootstrap.sh               installs the tools, pinned
  install.sh                 copies the harness into another repo and writes missing starter files
  CONTRACTS.md               file formats; the harness's interface
  DESIGN.md                  this file
  VERSION                    0.4.0
project/                     one project's use of the harness
  claudex.json               every project-specific setting
  hooks/                     project steps the harness calls (e.g. pre-checks)
.archon/workflows/           rendered workflows (not committed)
state/                       checkpoints per feature; forge requests (not committed)
specs/<NNN-feature>/         spec.md, plan.md, decisions.md, gaps/
```

Scripts:

| Script | Job |
|---|---|
| `lib.sh`, `cfg.sh` | Config loading (`CLAUDEX_ROOT`, `CLAUDEX_CONFIG`) |
| `brief.sh` | Parses the brief's first line; turns HARDEN on; writes the HARDEN prompt lines |
| `checks.sh` | Runs `checks[]` in order and writes `checks.json`. The same script gates locally and in CI |
| `review-pack.sh` | Builds the reviewer's only input; lists test edits since the post-build commit |
| `checkpoint.sh` | Updates and commits `state/<feature>.json` |
| `spec.sh` | Finds a feature's spec folder from `spec_dir` in its state (`get`); records it at design time (`new`, `snapshot`) |
| `impact.sh`, `rate.sh` | Keyword rule; combines it with Haiku's rating, never lowering it |
| `gap.sh`, `gaps.sh` | Settles or parks one gap; lists unsettled gaps |
| `forge.sh` | GitHub writes: `gh` when logged in, otherwise a request file |
| `feature.sh` | One branch and worktree per feature |
| `run.sh`, `render.sh` | Archon wrapper; template rendering |
| `secret-guard.sh` | Masks generated secrets in CI and scans logs for them |
| `product-grep.sh` | Fails if a product name appears under `harness/` |
| `metrics.py`, `ci-history.sh`, `lighthouse.sh`, `scorecard.py` | Eval engine |
| `selftest.sh` | 43 self-tests (brief parsing, HARDEN, state, review pack, forge), run in CI |

## 4. Config and contracts

Everything project-specific is in one file, `project/claudex.json`. The fields and every file format the workflows exchange (`checks.json`, gap file, `decisions.md`, review verdict, ship verdict, state file, forge request, brief) are in [CONTRACTS.md](CONTRACTS.md), contract version 1.

Rules that keep the harness reusable:

1. No product names, paths or commands under `harness/`. `product-grep.sh` checks this in CI.
2. The harness's CI tests it on `fixture/`, not on the app.
3. Stack-specific steps (secrets, browsers, migrations) are project hooks.
4. Install is a copy with a version stamp. Later the harness can move to its own repo as a pinned release.

## 5. Models

The config names a model per step and tier (section 1). Haiku jobs that are built: the clarify impact rating, the gap impact rating, and check and CI failure triage. Designed but not built: a status digest for the orchestrator, an issue tier check, and a review finding sort.

Rules for changing a model:

1. Judge cost per completed feature, not per call. A cheaper spec that causes an extra fix round isn't cheaper.
2. Try the stronger model at lower effort before adding another model to a step.
3. On failure, escalate the step to the stronger model and record it.

## 6. Gates and impact

Each clarify question and gap gets a rating:

- **Low** (wording, layout, defaults): the orchestrator answers and logs it.
- **Medium** (user-facing behaviour, data model): the orchestrator answers with a reason.
- **High** (sign-in, sessions, data access, secrets, hard to undo): parked in `decisions/PENDING.md`. The owner answers; that feature waits.

`rate.sh` takes Haiku's rating and the keyword rule's result and keeps the higher. "Uncertain" counts as one level up. The keyword rule (`impact.sh`, `high_keywords[]`) matches substrings, so "accessible" matches "access". It gave four false Highs in the run [C10]. Whole-word matching is change 2 in section 11.

Every answer goes in `decisions/SIMULATED.md` with its rating and who decided.

## 7. Gaps during build

A gap is a question the spec doesn't answer, found by Codex while building. Codex stops and writes `specs/<feature>/gaps/G<n>.json` with 2 or 3 options, a recommendation, the risk if wrong and a size (small or big). The build loop ends and the workflow pauses at the gap gate.

| Rating | What happens |
|---|---|
| Low or Medium, small | The orchestrator decides. `gap.sh` adds one line to `specs/<feature>/decisions.md`; re-run the build |
| High, or any big gap | Parked in `decisions/PENDING.md`. The owner writes the decision into `decisions.md`; re-run the build. A big gap also becomes a `gap` issue |

`decisions.md` wins over `spec.md` where they conflict. The spec stays as approved.

The gap path worked live on the fixture (F0, and again during the PR #54 checks). No real feature raised a gap in the run [C11]. CI doesn't test it yet (change 5).

## 8. HARDEN

For security-sensitive features. It turns on from the brief's first line, a whole-word keyword match, or the feature's state file, and must be high tier. When on, the plan has one task per checklist item, the review checks each item, and test edits since the post-build commit are listed on the PR. The engine never merges it: the merge gate is skipped, and a review that doesn't approve opens a draft PR with the findings.

Full rules are in CONTRACTS.md, HARDEN. Verified live on 2026-12-02 (PR #54): build, CI fix and re-ship, the edit list, the reviewed head, `pr-open`, and stops on a failed state write or a missing Git comparison. Verified only at node level: the draft PR on a rejected review.

The merge block that matters is outside the harness: branch protection that requires the owner's review. The base branch has none today, and the orchestrator uses the owner's GitHub account (change 7).

## 9. Reliability

Each rule comes from a failure in this run or an earlier one.

| Rule | Built? |
|---|---|
| Plain checks in one script, the same locally and in CI, including WebKit | Yes [C20] |
| Every workflow ends by committing its state; any run can resume | Yes |
| Failures stop the run: a failed state write, a missing Git comparison, an empty diff | Yes, since PR #54 |
| Reviewer gets an inlined pack and no tools, and must rule on every test edit | Yes |
| Changed e2e specs re-run (`e2e_repeat`) to catch flakes | Yes |
| Generated secrets masked in CI; logs scanned for them; Gitleaks | Yes |
| Codex installs nothing and has no network: installs happen in bash nodes | Yes |
| Never copy Codex's `auth.json`; log in on each machine | Yes (rule, `PREFLIGHT.md`) |
| A smoke feature (F0) through every workflow before real features | Done by hand before the run; not in CI |
| Keep the orchestrator session active while builds run | Rule only: the cloud machine restarted while idle and killed builds [C18] |

## 10. Where the build differs from the first design

| First design (`37ed54f`) | As built |
|---|---|
| Config in `claudex.yaml` | `claudex.json` |
| Prompts as separate files under `prompts/` | Prompts inline in the workflow templates |
| `adapters/` folder with forge and scheduler adapters | Forge adapter is `scripts/forge.sh`; no scheduler adapter |
| `CHECKPOINT.md` written by each workflow | `state/<feature>.json` per feature; `../CHECKPOINT.md` kept by hand for the run |
| Scripts under `.archon/scripts/`, runs with `--workflow-source` | Scripts under `harness/scripts/`; `run.sh` runs in place with `--no-worktree` |
| Spec Kit vendored | Spec Kit installed by `bootstrap.sh` (pinned v1.4.5); its skills are in `.claude/skills` |
| Budget caps per node | Not set |
| Cloud Codex login with an API key | ChatGPT login, kept on purpose |
| `forge.sh` ops include `pr-checks` | Ops are `pr-create`, `issue-create`, `merge`; CI results come back through the PR gate |
| Review before a merge only | Plus HARDEN (section 8), added after the run |

## 11. Not built yet

From the report's post-run review (changes 1 to 9) and the PR #54 checks. Change 9 (HARDEN) is done.

| # | Change | State |
|---|---|---|
| 1 | Run on a host that doesn't restart while the session is idle, or as GitHub Actions jobs with `archon workflow resume` | Not started |
| 2 | Whole-word keyword matching in `impact.sh`, and a second check that may confirm Low with a logged reason | Not started. `brief.sh` already matches whole words for HARDEN |
| 3 | A `claudex-conflict` workflow; find a feature's spec folder from its state, not folder order | Half done: spec folder from state (`spec.sh`) is on branch `claudex-harness-install-and-design-doc`, not merged. No conflict workflow |
| 4 | A protected access-rule test for every data type (owner, other user, signed out), plus one Claude review before a high-tier PR | Not started |
| 5 | Gap-path smoke test in CI | Not started |
| 6 | A CI guard that fails any agent change to acceptance tests, `harness/` or `.github/` | Not started |
| 7 | Agent PRs and merges under a bot or app identity; branch protection that needs the owner's approval | Not started. Blocks unattended use |
| 8 | Owner delegation recorded as a decision row with its scope; a high-tier merge still needs the owner | Partly: HARDEN blocks engine merges; the delegation row isn't built |
| — | `install.sh` tested in a second repo | Installs into an empty scratch repo at its root and `archon validate` passes (10 workflows). Installing into a subfolder gives skills warnings because Spec Kit puts its skills in the subfolder's `.claude`. No feature run in an installed copy yet |

Other open items:

- Codex cost per feature isn't recorded. Archon gives tokens only.
- The orchestrator session's cost isn't metered.
- Features built before PR #54 have no `postbuild`, so a HARDEN re-ship of one refuses to start until it's rebuilt.
- If the base branch is merged into a feature branch after its build, test files changed by that merge are listed as test edits too.
