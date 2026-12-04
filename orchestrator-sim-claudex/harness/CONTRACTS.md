# Harness contracts (version 1)

These file formats are the harness's interface. A project hook or replacement script may change how a file is produced, not its shape.

## Config: `claudex.json`

| Field | Meaning |
|---|---|
| `version` | Contract version, `1` |
| `project` | Project name, for messages only |
| `base_branch`, `branch_prefix`, `label` | Integration branch, prefix for feature branches, GitHub label |
| `app_dir`, `spec_dir` | Paths relative to the folder holding `harness/`. Spec Kit creates one folder per feature under `spec_dir` |
| `checks[]` | `{name, run}` in order; each `run` executes in `app_dir` |
| `e2e_repeat` | `{glob, times, run, self_repeats}`: changed e2e specs re-run to catch flakes |
| `hooks.pre_checks` | Script run in `app_dir` before the checks (secrets, browsers), or `null` |
| `secrets[]` | Names of env vars the hook generates; masked in CI and scanned for in logs |
| `lockfiles[]` | Left out of the review diff |
| `high_keywords[]` | Any match forces an impact rating of High |
| `harden.keywords[]` | Whole-word matches in a brief turn HARDEN on. HTML comments, and the first paragraph and list items of an "Out of scope" section, are not matched |
| `harden.threat_model.actors[]`, `harden.threat_model.entry_points[]` | Who attacks and which ways in the project has. The HARDEN threat model must name each one; an entry point the app lacks is listed as "not present". Empty lists require nothing |
| `harden.tests_first.label`, `.paths[]`, `.branch_suffix` | HARDEN tests first: the PR label (default `tests-first`), where abuse-case tests live (guard pattern rules), and the tests branch suffix (default `-tests`). Put the paths in `guard.protected` too, so agent changes to them need the owner |
| `harden.checklist_extra` | Path to project-specific hardening items, read with `harness/hardening/CHECKLIST.md`, or `null` |
| `guard.agent_label` | Label the forge puts on every PR it opens (default `bengine`). A PR that has it, or ever had it, is agent work for `guard.sh ci` |
| `guard.agent_logins[]` | GitHub logins whose PRs are agent work (the bot). CI also reads the repo variable `CLAUDEX_AGENT_LOGIN` |
| `guard.protected[]` | Paths an agent change must not touch. Relative to the folder holding `harness/`; a leading `/` means the repo root. `*` and `**` match across folders |
| `test_config[]` | Test config files (paths from the project folder), such as the Playwright and Vitest configs and `package.json`. Changes to them after the build count as test edits |
| `fix_rounds` | Codex fix rounds per check failure. The review has one address round, fixed in `ship.yaml`; `render.sh` refuses a config that still sets `address_rounds` |
| `gap_thresholds` | When to ask the owner for clearer briefs |
| `ci.name`, `ci.files{ci,guard,dast}`, `ci.branches[]` | Rendered into the CI workflows by `ci-render.sh`: workflow name prefix (default `claudex-<project folder>`), file names under `.github/workflows/` (default `<name>.yml`, `<name>-guard.yml`, `<name>-dast.yml`), PR base branches (default `base_branch` and `<branch_prefix>**`) |
| `ci.own_jobs[]`, `ci.node_version`, `ci.env_file`, `ci.artifacts[]`, `ci.product_words[]` | Read by the checks workflow at run time: checks that get a job of their own, Node version (empty: none set up), the env file in `app_dir` holding generated secrets (default `.env`), report paths uploaded as the `reports` artifact, words that must not appear under `harness/` |
| `ci.dast.url`, `ci.dast.branch_prefix` | DAST workflow: where the started app answers (default `http://localhost:3000`); optional head-branch prefix that also triggers the scan besides the `harden` label |
| `models` | Model per step: `spec`, `plan`, `review` by tier; `triage`; `build.model`, `build.effort` by tier |

## `checks.json`

`{"ok": bool, "checks": [{"check": str, "status": "pass"|"fail", "seconds": int}]}`. One `<check>.log` per check in the same folder.

`checks.sh` runs every check by default (the engine's local gate). Two environment variables split the checks across CI jobs so that each has its own status:
- `CLAUDEX_ONLY="a b"` runs only those config checks. It skips the hook, the e2e repeat, the guard and the secret scan, and fails if no name matches.
- `CLAUDEX_SKIP="a b"` skips those config checks and runs everything else.

## CI workflows: `ci-render.sh`

`harness/templates/ci.yml`, `guard.yml` and `dast.yml` are rendered into the repo's `.github/workflows/` by `ci-render.sh write` (missing files only; `--force` overwrites). `install.sh` runs it. `ci-render.sh check` exits 1 when a workflow differs from its rendering; the checks workflow's harness job runs it, so a hand edit fails CI.
- Checks (`ci.yml`): a plan job reads the config; one job per `ci.own_jobs` check (`CLAUDEX_ONLY`); the app job runs the rest (`CLAUDEX_SKIP`), scans its output for generated secrets, runs `project/hooks/ci-report.sh` and uploads `ci.artifacts`; the harness job runs the self-test, the product-name check, `ci-render.sh check` and the fixture checks.
- Guard (`guard.yml`): job `harden-guard`, `guard.sh ci` from the base commit, on every PR into `ci.branches`.
- DAST (`dast.yml`): job `zap-baseline`, ZAP baseline against `ci.dast.url`, on PRs labelled `harden` (or `ci.dast.branch_prefix`). Report-only.
Project hooks, all optional except `ci-serve.sh` for DAST, run from the project folder: `project/hooks/ci-setup.sh` (toolchain; gets `CLAUDEX_CI_JOB` = `app`, `dast` or an own-job check name; runs as the runner user), `project/hooks/ci-serve.sh` (build and start the app in the background, then return), `project/hooks/ci-report.sh` (print report totals).

## Gap file: `<spec>/gaps/G<n>.json`

`{"question", "options": [{"id","summary","tradeoff"}] (2-3), "recommendation", "risk_if_wrong", "size": "small"|"big"}`

## `decisions.md`

One line per decision: `- <decision> (<log id>, <gap id>)`. Wins over `spec.md` on conflict. A restart folds it into the new spec and clears it.

## Review verdict (review node output)

`{"verdict": "approve"|"changes_requested", "ac": [{"ac","status": "met"|"partial"|"missing","evidence"}], "findings": [{"severity": "critical"|"important"|"minor","file","issue"}], "test_edit_rulings": [{"file","ruling": "accept"|"reject","why"}], "cannot_verify": [str]}`

## Checkpoint: `state/<feature>.json`

`{"feature","state","next","branch","head","gaps_mid_build","at","spec_dir","harden"?,"postbuild"?}`. `checkpoint.sh` updates the file in place and keeps fields it doesn't set. State `built` also records `postbuild`, the commit the build ended on. `brief.sh` adds `"harden": true` when HARDEN turns on. If the file isn't valid JSON or can't be written, `checkpoint.sh` and `brief.sh` exit 1 and the workflow node fails.

Ship states: `reviewed` or `changes-requested` (at push), then `merged`, `pr-open` or `pr-draft`.

`spec_dir` is the feature's spec folder relative to the project root (for example `specs/004-auth-own-todos`). The design workflow records it once, as the single folder Spec Kit created during that run (`scripts/spec.sh new`), and later checkpoints keep it. Build, ship and the review pack read it with `scripts/spec.sh get <feature>` and fail if it is missing. No step picks a spec folder by number or as the newest, because two branches can create the same number.

## Guard: `guard.sh`

`guard.sh local [base-ref]`: when `CLAUDEX_AGENT=1` (the build, ship and CI-fix workflows set it for `checks.sh`), fails if `base...HEAD`, uncommitted or untracked files touch `guard.protected`. Otherwise passes with a note. `checks.sh` runs it as the `guard` check.
`guard.sh ci <pr> <base-sha> <head-sha>`: fails if the PR is agent work (label now or ever, or an agent login) and its diff touches `guard.protected`. Fails closed when GitHub can't be read. CI (the guard workflow rendered from `templates/guard.yml`, `pull_request`) runs the base commit's copy of the script and config in a separate worktree, so a PR can't change the guard it is checked by; a change to the workflow file itself is a `.github/` change for Code Owner review.
Output lists every protected file touched. Exit 0 pass, 1 fail, 2 usage.

## Forge request: `state/forge/<time>-<op>.json`

`{"op": "pr-create"|"issue-create"|"merge"|"pr-merged", "args": [...], "label", "note"?}`. With `gh`, `pr-merged <pr>` prints `{"merged","merge_sha","merged_by","base"}` and exits 0 only when merged. Written when `gh` isn't logged in; the orchestrator carries it out. A fifth `pr-create` arg is an extra label for the PR (`harden`); a sixth, `draft`, opens it as a draft. With `gh`, a re-ship updates the branch's open PR (body, label, draft state) instead of opening a second one. A `pr-create` request carries `agent_label`; the orchestrator adds that label. With `gh`, every PR gets `guard.agent_label`, and `CLAUDEX_BOT_TOKEN`, when set, is used as `GH_TOKEN`. A `merge` request carries a note: a PR labelled `harden` is merged only by the owner.

## Review pack: `review-pack.sh`

Writes the reviewer's input and `head.txt` (`Reviewed head: <sha>`, `Test edits listed since: <sha>`). Exits 1 if the base ref or fix base can't be found, a `git diff` fails, the fix base isn't in the branch's history, or the diff against the base is empty. The ship node fails with it, so no review runs.

## Ship verdict (verdict node output)

`{"from","pass","handoff": "ready"|"draft"|"stop","reviewed_head","harden_test_edits": [str],"error"?}`. `ready`: approved. `draft`: HARDEN and not approved; the PR opens as a draft with the findings and rejected test edits in its body. `stop`: not approved without HARDEN, or no completed review or an incomplete pack; the run is cancelled and nothing is pushed. The push node fails if anything but `state/` changed between the reviewed head and the pushed head.

## Brief

The run message: first line `FEATURE <id> ISSUE #<n> TIER <normal|high> [HARDEN]`, then the issue or brief text.

## HARDEN

Security hardening for one feature. It is on when the brief's first line ends in `HARDEN`, when `harden.keywords` match the brief, or when `state/<feature>.json` already says `"harden": true`. `brief.sh` records it there, so design, build, ship and CI-fix keep it even if a later brief is shorter. Nothing in a run turns it off, and a HARDEN brief must be `TIER high` (`brief.sh` refuses otherwise). When on:

- After `specify`, the design workflow writes `specs/<feature>/threat-model.md` (model `models.threat_model.model`, effort `models.threat_model.effort`; default the high-tier spec model at `high`). It has Assets, Actors, Entry points (from `harden.threat_model`) and an Abuse cases table, each row mapped to H items. `threat-model.sh check` validates it deterministically, and the run stops if the check fails. The plan gets a tested task for every abuse case, and the spec approval gate covers the threat model.
- Tests first. After the spec gate, the design workflow writes the abuse-case acceptance tests (one or more per threat-model abuse case, plus any expected-outcome data the suite reads) under `harden.tests_first.paths`. `tests-first.sh open` commits them on `<feature-branch><branch_suffix>`, pushes it, and opens a PR **into the feature branch** with the `tests-first` label; it refuses any file outside the paths. The owner reviews and merges it there, so the base branch stays green while the tests fail. The build workflow's first node, `tests-first.sh gate`, refuses a HARDEN build until that PR is merged by someone who is not an agent login and its merge commit is in the branch; it records `tests_first.merge_sha` in the state file.
- Guard and tests first. A PR labelled `tests-first` passes `guard.sh ci` only if every file it changes is under the tests-first paths; Code Owner review and the owner's merge still apply. In an agent PR, a protected file under those paths is allowed only if it is byte-identical to its copy in an owner-merged tests-first PR into the PR's head branch (read from GitHub; one merged by an agent login doesn't count). Locally the same check uses `tests_first.merge_sha` from `state/*.json`; CI is the authority. Any edit to those tests in the build is a protected-path failure.
- The planner adds a Hardening section to `plan.md`: one task per item in `harness/hardening/CHECKLIST.md` (and `harden.checklist_extra`), each with a test, or marked n/a with a reason.
- The builder, fix, address and CI-fix rounds are told those tests and test config are final once committed, and to say why if they change one.
- The reviewer checks every checklist item; an item that applies and isn't done is an important finding.
- Test and test-config files changed since the post-build commit (`postbuild` in the state file) are listed in the PR body for the owner, whatever the reviewer ruled. This covers fix, address and CI-fix rounds across re-ships. Ship refuses to start without `postbuild`, and fails if the list can't be built.
- The PR body names the reviewed head and the pushed head.
- If the review doesn't approve, the PR opens as a draft with the findings visible, instead of the run ending with no PR.
- The PR gets the `harden` label and a body line saying the owner merges it.
- The engine never merges it (code, not prompt): `merge-gate` is skipped and `checkpoint-harden` records `pr-open` (or `pr-draft`). `forge.sh merge` also refuses a PR labelled `harden`, and refuses any merge when it can't read the labels.

Owner delegation does not lift any of this. The hard block on merging is outside the harness: branch protection on the base branch that requires the owner's review. Without it, anyone with the owner's token can still merge.

Known limit: if the base branch is merged into the feature branch after the build, test files changed by that merge are listed too.
