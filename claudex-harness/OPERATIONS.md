# claudex-harness: operational model

How people and agents run the harness: who does what, how a feature moves, how to watch runs, what to do when something fails, and how the harness itself is changed and released. The system design is in [DESIGN.md](DESIGN.md); file formats in [harness/CONTRACTS.md](harness/CONTRACTS.md).

Commands below run from the project folder (the one holding `harness/` and `project/`), unless a line says otherwise.

## 1. Roles

| Role | Who | Does | Never does |
|---|---|---|---|
| Owner | A person | Writes or approves briefs; answers High-impact questions and gaps; labels draft PRs `owner:accept` or `owner:rework`; merges HARDEN PRs and tests-first PRs; sets branch protection | — |
| Orchestrator | A Claude Code session | Starts and chains workflows; answers Low and Medium gates with a logged reason; carries out forge requests; reports | Writes product code, specs or reviews; adds or removes `owner:*` labels; merges a HARDEN PR |
| Archon | `archon` CLI on the machine | Runs workflow nodes, holds gates, records runs and Claude cost | Decide anything: it records who answered a gate but doesn't check it |
| Claude nodes | Models from `models` in the config | Spec, clarify, plan, review, triage, threat model | Run tools during review (the review node has none) |
| Codex nodes | `models.build`, `models.verify` | Build, fix, address review, CI fix, 2b judge | Install packages or use the network |
| CI | GitHub Actions, rendered from `harness/templates/` | Checks, protected-path guard, DAST on HARDEN PRs | — |
| Harness maintainer | A person or session working in the harness repo | Changes the engine, tests it, releases versions | Edit a project's installed `harness/` copy |

Decision rights by impact (harness/DESIGN.md section 6): Low and Medium questions and small gaps are the orchestrator's, logged in `decisions/`; High ones and big gaps are parked in `decisions/PENDING.md` for the owner, and only that feature waits.

## 2. Environments

| Where | Used for | Notes |
|---|---|---|
| Owner's machine or a long-lived host | Running workflows | Needs every tool in `scripts/doctor.sh`, plus Codex and Claude Code logged in. Archon's run history lives in that machine's `~/.archon` |
| Cloud Claude Code session | Orchestrating, harness work | The container can be replaced while idle, which kills running builds (harness/DESIGN.md section 9). Keep the session active during builds, or run on a host that doesn't restart |
| GitHub Actions | CI for the project and for the harness | Ubuntu for project CI; Ubuntu and macOS for harness tests |

Log in to Codex on each machine. Never copy `~/.codex/auth.json` between machines.

## 3. Setting up a project

1. **Tools.** On Linux x64 as root: `harness/bootstrap.sh` (pinned Archon, Codex, Gitleaks, Spec Kit, Playwright deps). On macOS: `brew install bash coreutils jq gitleaks`, then Archon, Codex, Spec Kit and Claude Code by their own instructions. Check with `harness/scripts/doctor.sh`.
2. **Install.** From a harness checkout: `harness/install.sh <project-folder>` (`--no-speckit` to skip Spec Kit).
3. **Configure** `project/claudex.json`. At minimum:
   - `checks[]`: the project's install, lint, type, test and build commands. Until this is set, `checks.sh` fails on purpose.
   - `owner`: the owner's GitHub login. Without it, owner decisions and merges are refused.
   - `app_dir`, `spec_dir`, `lockfiles[]`, `test_config[]`, `e2e_repeat`, `verify.runners[]` for the project's stack.
   - `guard.protected[]` and `harden` settings, reviewed for the project.
4. **Agent rules.** Fill in `AGENTS.md` (the template keeps the harness rules: no installs, tests first, never weaken a test, gap file when unsure).
5. **Render and check.** `harness/scripts/render.sh`, then `archon validate workflows --workflow-source .`, then `harness/scripts/ci-render.sh check`.
6. **GitHub.** Commit and push the files. Then the owner sets branch protection on `base_branch` requiring their review, and ideally gives agent PRs a bot identity (`CLAUDEX_BOT_TOKEN`, `guard.agent_logins`). Without these, anyone holding the owner's token can merge.
7. **Smoke test.** Run one small feature (F0) through design, build and ship before real work: [harness/FIRST-FEATURE.md](harness/FIRST-FEATURE.md).

## 4. A feature, start to finish

```
owner + orchestrator shape the feature → brief (issue or markdown)
  → feature.sh start <id>                    one branch and worktree per feature
  → run.sh claudex-design-<tier>  <worktree> <brief>
       [clarify gate] [spec gate]            orchestrator answers Low/Medium; High waits for the owner
  → run.sh claudex-build-<tier>   <worktree> <brief>
       [gap gate]                            settle small gaps; park High or big ones
  → run.sh claudex-ship-<tier>    <worktree> <brief>
       checks → fixes → review → verifier → PR
       [PR gate: CI] [merge gate]            normal tier may merge; HARDEN never
  → CI red at the PR gate: run.sh claudex-cifix-<tier> <worktree> <brief + CI log>
  → state/<feature>.json: merged | pr-open | pr-draft
```

- The brief's first line is `FEATURE <id> ISSUE #<n> TIER <normal|high> [HARDEN]`.
- Each workflow ends by committing `state/<feature>.json`. The orchestrator reads it to decide the next step.
- Gates wait as long as needed. Answer with `harness/scripts/run.sh approve <run-id> <text>` (or `reject`).
- HARDEN features add a threat model and a tests-first PR the owner merges before the build can start (harness/CONTRACTS.md, HARDEN).

The owner's queue:

| Signal | Where | Owner's action |
|---|---|---|
| High-impact question or big gap | `decisions/PENDING.md`, plus a `gap` issue for a big gap | Write the decision; the orchestrator re-runs the step |
| Tests-first PR | PR into the feature branch, label `tests-first` | Review and merge. Only a merge by `owner` or a login in `harden.tests_first.approvers` counts |
| Draft PR (`pr-draft`) | Label `needs-owner`, plus a nudge | Label `owner:accept` or `owner:rework` |
| HARDEN PR ready | PR labelled `harden` | Review and merge |

Nudges go out through `nudge.sh`: a PR comment by default (reaches the owner only when `gh` acts as a bot), or ntfy with `CLAUDEX_NUDGE=ntfy`.

## 5. Watching runs

| Question | Command |
|---|---|
| What's running or paused? | `archon workflow status` |
| Recent runs, any status | `archon workflow runs` |
| One run's detail, transcript, files | `archon workflow get <id>`, `archon workflow logs <id>`, `archon workflow artifacts <id>` |
| Where is each feature? | `jq '{feature,state,next,branch}' state/*.json` |
| Web dashboard | `ARCHON_TELEMETRY_DISABLED=1 archon serve`, then `http://localhost:3090`. Shows runs from this machine's `~/.archon` only |
| Is CI green? | The PR's checks; `harness/scripts/ci-history.sh` for history by label |
| How did a batch of features go? | `claudex-eval` workflow: run history, CI history, Lighthouse, scorecard issue |

Archon's own Metrics page stays empty for this harness: the harness computes its metrics in `metrics.py`, not as Archon metric records [Likely].

## 6. When something fails

| Symptom | Cause | Action |
|---|---|---|
| A run sits at a gate | Waiting for an answer | Answer it, or park the question for the owner |
| A run vanished mid-build | Host restarted | `archon workflow resume <run-id>`; the workflow's state file says where it was |
| `checks: config has no checks` | Starter config | Set `checks[]` in `project/claudex.json` |
| `render: config is missing: …` | A template value has no config field | Add the field (starter value in `harness/templates/claudex.json`) |
| Build stopped on a gap file | The spec doesn't answer something | Settle it with `gap.sh` (small, Low/Medium) or park it; re-run the build |
| Ship ended with `stop` | Review didn't approve a normal feature, or the pack was incomplete, or the tree changed while the judge ran | Read the run's artifacts. A tree change is a safety stop: check what changed before re-running |
| Draft PR | HARDEN review didn't approve, or the verifier contradicted the review | Owner decides with `owner:*` labels. On `rework`, re-run build with the findings, then ship |
| `feature.sh start` exits 5 | The feature it stacks on is an undecided draft | Work on features that don't depend on it; retry later |
| `feature.sh start` exits 6 | The worktree folder exists but belongs to another repository or branch | Look at the folder; remove it with `git worktree remove` only if its work is pushed or not needed |
| `checkpoint.sh` exits 1 after a commit failure | A hook or Git refused the commit | Fix the cause and re-run the step; the state file is not recorded until it is in HEAD |
| Ship ends `pr-open` with "merge not confirmed" | GitHub didn't show the PR merged at the pushed head into the base | Check the PR. Merge that head with `forge.sh merge <pr> <sha>`, then re-run ship |
| `install.sh`: "does not render … nothing replaced" | The new version needs a config field the project lacks | Add the field (starter value in `harness/templates/claudex.json`), re-run install |
| CI red on a PR | Check failure | `claudex-cifix-<tier>` with the CI log |
| Guard failed in CI | An agent change touched `guard.protected` | Don't override. The change goes through the owner |
| Codex can't log in | New machine or container | Owner logs in on that machine. Don't copy `auth.json` |
| `doctor.sh` reports MISSING | Tool not installed | Install it; on macOS usually `brew install bash coreutils` |

## 7. Changing and releasing the harness

While the harness is staged in lab:

1. Edit `claudex-harness/harness/`. Never edit `orchestrator-sim-claudex/harness/`.
2. Add or update a self-test or install-test case for the change.
3. `claudex-harness/tests/run-all.sh` must pass.
4. Bump `harness/VERSION` when behaviour or config changes (DESIGN.md section 8).
5. Refresh lab's copy in the same PR: `claudex-harness/harness/install.sh orchestrator-sim-claudex`. The `pinned` CI job fails if you forget.
6. Note the change in `AUDIT.md` or `harness/DESIGN.md` when it closes or opens a known gap.

After extraction:

1. Change, test and bump `VERSION` in the harness repo; CI runs the same `tests/run-all.sh` on Ubuntu and macOS.
2. Merge, then tag `v<VERSION>` and push that one tag by name (`git push origin refs/tags/v<VERSION>`).
3. Each project upgrades when it chooses: clone the tag, run its `harness/install.sh <project-folder>`, re-run `render.sh` and `ci-render.sh check`, commit. Project files are kept.
4. Read the release's changes for new config fields. A field the templates need and the config lacks stops `render.sh` with its name.

## 8. Security practice

- Secrets: never commit `.env`, databases or auth files. `checks.sh` runs Gitleaks on the branch and the app folder. Generated secrets listed in `secrets[]` are masked in CI logs.
- Protected paths: agent changes to `guard.protected` (starter value: `tests/acceptance/**`, `harness/**`, `project/**`, `/.github/**`) fail locally and in CI.
- Merges: HARDEN PRs are never merged by the engine (code, not prompt). The real block is branch protection requiring the owner's review.
- Owner decisions are GitHub labels added by the `owner` login. Chat answers and Archon gate answers are not decisions.

## 9. Cost

Archon records the cost of Claude nodes per run (visible in `archon workflow runs` and the dashboard). It records Codex tokens but not cost, and doesn't meter the orchestrator session. The lab simulation's Claude cost for F1 to F4 was $9.28 (harness/DESIGN.md section 1). There is no budget cap per node.

## 10. Known gaps in this model

- Unattended runs aren't safe yet: no bot identity and no branch protection (harness/DESIGN.md section 11, change 7).
- Nobody is paged when a host restart kills a build. Someone has to notice and resume.
- The dashboard and run history are per machine; there is no shared view across hosts.
- Outside lab, one feature has run design, build and ship in a fresh install, but without GitHub: the PR, CI and merge steps are untested there.
