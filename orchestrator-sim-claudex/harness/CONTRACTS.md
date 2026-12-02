# Harness contracts (version 1)

These file formats are the harness's interface. A project hook or replacement script may change how a file is produced, not its shape.

## Config: `claudex.json`

| Field | Meaning |
|---|---|
| `version` | Contract version, `1` |
| `project` | Project name, for messages only |
| `base_branch`, `branch_prefix`, `label` | Integration branch, prefix for feature branches, GitHub label |
| `app_dir`, `spec_dir` | Paths relative to the folder holding `harness/` |
| `checks[]` | `{name, run}` in order; each `run` executes in `app_dir` |
| `e2e_repeat` | `{glob, times, run, self_repeats}`: changed e2e specs re-run to catch flakes |
| `hooks.pre_checks` | Script run in `app_dir` before the checks (secrets, browsers), or `null` |
| `secrets[]` | Names of env vars the hook generates; masked in CI and scanned for in logs |
| `lockfiles[]` | Left out of the review diff |
| `high_keywords[]` | Any match forces an impact rating of High |
| `harden.keywords[]` | Whole-word matches in a brief turn HARDEN on. HTML comments, and the first paragraph and list items of an "Out of scope" section, are not matched |
| `harden.checklist_extra` | Path to project-specific hardening items, read with `harness/hardening/CHECKLIST.md`, or `null` |
| `test_config[]` | Test config files (paths from the project folder), such as the Playwright and Vitest configs and `package.json`. Changes to them after the build count as test edits |
| `fix_rounds`, `address_rounds` | Limits per feature |
| `gap_thresholds` | When to ask the owner for clearer briefs |
| `models` | Model per step: `spec`, `plan`, `review` by tier; `triage`; `build.model`, `build.effort` by tier |

## `checks.json`

`{"ok": bool, "checks": [{"check": str, "status": "pass"|"fail", "seconds": int}]}`. One `<check>.log` per check in the same folder.

## Gap file: `<spec>/gaps/G<n>.json`

`{"question", "options": [{"id","summary","tradeoff"}] (2-3), "recommendation", "risk_if_wrong", "size": "small"|"big"}`

## `decisions.md`

One line per decision: `- <decision> (<log id>, <gap id>)`. Wins over `spec.md` on conflict. A restart folds it into the new spec and clears it.

## Review verdict (review node output)

`{"verdict": "approve"|"changes_requested", "ac": [{"ac","status": "met"|"partial"|"missing","evidence"}], "findings": [{"severity": "critical"|"important"|"minor","file","issue"}], "test_edit_rulings": [{"file","ruling": "accept"|"reject","why"}], "cannot_verify": [str]}`

## Checkpoint: `state/<feature>.json`

`{"feature","state","next","branch","head","gaps_mid_build","at","harden"?}`. `checkpoint.sh` updates the file in place and keeps fields it doesn't set. `brief.sh` adds `"harden": true` when HARDEN turns on.

## Forge request: `state/forge/<time>-<op>.json`

`{"op": "pr-create"|"issue-create"|"merge", "args": [...], "label", "note"?}`. Written when `gh` isn't logged in; the orchestrator carries it out. A fifth `pr-create` arg is an extra label for the PR (`harden`). A `merge` request carries a note: a PR labelled `harden` is merged only by the owner.

## Brief

The run message: first line `FEATURE <id> ISSUE #<n> TIER <normal|high> [HARDEN]`, then the issue or brief text.

## HARDEN

Security hardening for one feature. It is on when the brief's first line ends in `HARDEN`, when `harden.keywords` match the brief, or when `state/<feature>.json` already says `"harden": true`. `brief.sh` records it there, so design, build, ship and CI-fix keep it even if a later brief is shorter. Nothing in a run turns it off, and a HARDEN brief must be `TIER high` (`brief.sh` refuses otherwise). When on:

- The planner adds a Hardening section to `plan.md`: one task per item in `harness/hardening/CHECKLIST.md` (and `harden.checklist_extra`), each with a test, or marked n/a with a reason.
- The builder, fix, address and CI-fix rounds are told those tests and test config are final once committed, and to say why if they change one.
- The reviewer checks every checklist item; an item that applies and isn't done is an important finding.
- Test and test-config files changed after the build are listed in the PR body for the owner, whatever the reviewer ruled. If that list can't be built, the verdict fails.
- The PR gets the `harden` label and a body line saying the owner merges it.
- The engine never merges it (code, not prompt): `merge-gate` is skipped and the checkpoint records `pr-open`. `forge.sh merge` also refuses a PR labelled `harden`, and refuses any merge when it can't read the labels.

Owner delegation does not lift any of this. The hard block on merging is outside the harness: branch protection on the base branch that requires the owner's review. Without it, anyone with the owner's token can still merge.

Known gap: test edits made by `claudex-cifix` before a re-ship are not listed on the PR, because the re-ship starts its own fix base.
