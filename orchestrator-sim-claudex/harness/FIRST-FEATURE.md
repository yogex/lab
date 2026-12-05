# First feature: from install to a reviewed PR

One small feature (F0) through design, build and ship in a project that has just installed the harness. Run it once before real work: it shows the setup is complete.

Tested 2026-12-05 in a fresh consumer (a small Node app in its own git repo, origin a local bare repo) installed from a candidate tag of the extracted repository. Design, build and ship ran with real Claude and Codex nodes, and Spec Kit created the spec folder. The run had no GitHub remote, so the PR, its CI and the merge were not exercised: ship wrote a forge request instead, and the merge gate correctly recorded `pr-open`, not `merged`. The steps that need GitHub are marked below.

Folders used below:

- `~/src/claudex-harness`: a checkout of the harness repository at a release tag
- `~/src/myapp`: your project's git repository. The examples install into its root, so the project folder (the one that will hold `harness/` and `project/`) is `~/src/myapp`. For a subfolder, install into that folder and run the project commands from it.

## 1. Before you start

From `~/src/myapp`, on the base branch, with a clean working tree:

- Your project's own tests pass.
- Codex and Claude Code are logged in on this machine.
- `gh` is logged in to the GitHub account that should open PRs. Without it, ship writes requests to `state/forge/` and you open the PR yourself.

## 2. Install

```sh
cd ~/src
git clone --branch v<version> <harness repository URL> claudex-harness
claudex-harness/harness/install.sh ~/src/myapp
```

Install needs bash 4+, git, jq, python3 and Spec Kit (`specify`); add `--no-speckit` to skip Spec Kit, but the design workflow needs it. Install writes `harness/`, `project/claudex.json`, `AGENTS.md`, `CLAUDE.md`, `.archon/`, the Spec Kit skills, three CI workflows in `.github/workflows/`, and a block in `.gitignore`. Existing files are kept.

Then, from `~/src/myapp`:

```sh
harness/scripts/doctor.sh      # nothing MISSING
```

## 3. Minimal config

In `~/src/myapp/project/claudex.json`, set your GitHub login and your project's checks:

```json
  "owner": "<your GitHub login>",
  "checks": [
    { "name": "install", "run": "npm install --no-audit --no-fund" },
    { "name": "test", "run": "npm test" }
  ],
```

Each `run` executes in `app_dir` (starter value `.`). Leave the other fields at their starter values for F0. Then, from `~/src/myapp`:

```sh
harness/scripts/checks.sh /tmp/claudex-checks   # exit 0 and "ok":true; one log per check in that folder
harness/scripts/render.sh                       # renders .archon/workflows/claudex-*.yaml (git-ignored)
harness/scripts/ci-render.sh check              # the three CI workflows match their templates
git add -A && git commit -m "Install claudex harness" && git push
```

`checks.sh` also runs the protected-path guard and a Gitleaks secrets scan after your checks.

## 4. The brief

Pick a change small enough to build in minutes. Open a GitHub issue for it, then write the brief to a file outside the repo, say `/tmp/f0.md`. The first line is fixed; the second line is the PR title.

```markdown
FEATURE F0 ISSUE #<issue number> TIER normal
F0: Greet in French
## Summary
Users can be greeted in French: greet(name, "fr") returns "Bonjour, <name> !". greet(name) is unchanged.

## Acceptance criteria
- AC1: greet("Ada", "fr") returns "Bonjour, Ada !".
- AC2: greet("Ada") and greet("Ada", "en") still return "Hello, Ada!".
- AC3: Unit tests cover AC1 and AC2.

## Out of scope
Other languages, locale detection, any UI.
```

If line 2 is blank or a heading, the PR title falls back to `F0 (issue #<n>)`. The full issue template is `project/ISSUE_TEMPLATE.md`.

## 5. Run it

From `~/src/myapp`:

```sh
wt="$(harness/scripts/feature.sh start F0)"     # creates branch claudex-f0 and its worktree; prints the path
harness/scripts/run.sh claudex-design-normal "$wt" /tmp/f0.md
```

The worktree is in `~/src/.claudex-wt/<repo>-<key>/F0/`, next to your repository. Each `run.sh` call returns when its workflow finishes or pauses at a gate. A paused run prints its run id and the question. Answer it from `~/src/myapp`, and `run.sh` resumes the run until the next gate or the end:

```sh
harness/scripts/run.sh approve <run-id> "<answer>"     # or: run.sh reject <run-id> "<reason>"
```

Then build and ship, the same way:

```sh
harness/scripts/run.sh claudex-build-normal "$wt" /tmp/f0.md
harness/scripts/run.sh claudex-ship-normal  "$wt" /tmp/f0.md
```

| Gate | Workflow | What it asks | Answer for F0 |
|---|---|---|---|
| Clarify | design | Questions about the spec, each rated Low, Medium or High | One line per question: `Q1: <answer> -- <reason> [D1]`. Low: accept the recommendation. High: reply `PARK` |
| Spec | design | Approve `specs/<nnn>-<name>/spec.md` and `plan.md` | Read both; approve, or reject with the reason |
| Gap (only if Codex stopped on an open question) | build | Settle a gap file | Answer it, or `PARK` it for the owner |
| PR | ship | Open the PR from the forge request (if `gh` didn't), wait for CI | `PR #<n> CI green <run url>`. CI red: run `claudex-cifix-normal` |
| Merge | ship | Merge exactly the pushed head shown | `harness/scripts/forge.sh merge <pr> <sha>`, then approve. Not merging: reject |

## 6. What you should see

| After | In the worktree (`$wt`) | On GitHub (not exercised in the test above) |
|---|---|---|
| design | `specs/001-<name>/spec.md`, `plan.md`; `state/F0.json` with `spec_dir`; one commit `spec+plan: …` | — |
| build | Code and tests on `claudex-f0`; `state/F0.json` state `built`, `next: run claudex-ship-normal` | — |
| ship, before the PR gate | `state/F0.json` state `reviewed`; branch pushed; `state/forge/*-pr-create.json` if `gh` isn't logged in | A PR from `claudex-f0` into `base_branch` titled from the brief's line 2, labelled `bengine` (`guard.agent_label`), body with the reviewed and pushed heads and a verifier table; your CI and the guard workflow running on it |
| ship, at the end | `state/F0.json` in a terminal state, committed and pushed | The PR merged or still open |

Terminal states in `state/F0.json`:

- `merged`: GitHub confirmed the PR merged at the pushed head into `base_branch`. Done.
- `pr-open`: the PR is open; `next` says why. "merge not confirmed" means the merge gate was approved but GitHub didn't show the merge.
- `pr-draft`: the review or the verifier didn't approve. The PR is a draft labelled `needs-owner`; label it `owner:accept` or `owner:rework`.

The verifier table's column "2a" stays `not_runnable` until `verify.runners` in the config says how to run one test file (CONTRACTS.md, Verifier). That is expected for F0.

If a step fails, read the run's log with `archon workflow logs <run-id>`, and see `CONTRACTS.md` for each file's format.
