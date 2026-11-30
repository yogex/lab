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

`{"feature","state","next","branch","head","gaps_mid_build","at"}`

## Forge request: `state/forge/<time>-<op>.json`

`{"op": "pr-create"|"issue-create"|"merge", "args": [...], "label"}`. Written when `gh` isn't logged in; the orchestrator carries it out.

## Brief

The run message: first line `FEATURE <id> ISSUE #<n> TIER <normal|high>`, then the issue or brief text.
