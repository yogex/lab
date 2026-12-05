# First feature: from install to a reviewed PR

One small feature (F0) through design, build and ship in a project that has just installed the harness. Run it once before real work: it shows the setup is complete.

Status: these steps match the scripts at this version, but no one has yet run them end to end in a fresh project outside lab. The closest evidence is the F0 smoke run inside lab (2026-11-29), which passed design, build, ship, a forced gap and a resume. Report anything that differs.

Commands run from the project folder (the one holding `harness/` and `project/`) unless a step says otherwise.

## 1. Before you start

- Tools: `harness/scripts/doctor.sh` reports nothing MISSING. Codex and Claude Code are logged in on this machine.
- `gh` is logged in, so the ship workflow can open the PR. Without it, ship writes a request to `state/forge/` and you open the PR yourself.
- The project's own checks pass on the base branch.

## 2. Minimal config

In `project/claudex.json`, set at least:

```json
{
  "owner": "<your GitHub login>",
  "checks": [
    { "name": "install", "run": "npm ci" },
    { "name": "test", "run": "npm test" }
  ]
}
```

Use your project's own commands; each runs in `app_dir` (starter value `.`). Leave the other fields at their starter values for F0. Then:

```sh
harness/scripts/checks.sh /tmp/claudex-checks   # must pass on the base branch: exit 0, "ok":true; logs in that folder
harness/scripts/render.sh            # renders .archon/workflows/claudex-*.yaml
harness/scripts/ci-render.sh check
git add -A && git commit -m "Install claudex harness" && git push
```

## 3. The brief

Pick a change small enough to build in minutes, for example a new text constant with a unit test. Open a GitHub issue for it, then write the brief to a file, say `/tmp/f0.md`:

```markdown
FEATURE F0 ISSUE #<issue number> TIER normal

## Summary
<one or two sentences: what changes for the user>

## Acceptance criteria
- AC1: <observable result>
- AC2: <a unit test covers it>

## Out of scope
Everything else.
```

The full template is `project/ISSUE_TEMPLATE.md`.

## 4. Run it

```sh
wt="$(harness/scripts/feature.sh start F0)"     # branch claudex-f0 and its worktree; prints the path
harness/scripts/run.sh claudex-design-normal "$wt" /tmp/f0.md
harness/scripts/run.sh claudex-build-normal  "$wt" /tmp/f0.md
harness/scripts/run.sh claudex-ship-normal   "$wt" /tmp/f0.md
```

A workflow that reaches a gate pauses. `archon workflow status` shows it; answer with `harness/scripts/run.sh approve <run-id> "<answer>"`. Expect:

| Gate | Workflow | Your answer for F0 |
|---|---|---|
| Clarify questions | design | Answer them, or approve the recommendations |
| Spec | design | Read `specs/<nnn>-*/spec.md` and `plan.md`; approve |
| Gap (only if Codex stopped on an open question) | build | Settle it (`gap.sh`) or park it |
| PR (CI result) | ship | Approve once CI is green on the PR |
| Merge | ship | Merge the PR at the shown head with `harness/scripts/forge.sh merge <pr> <sha>`, then approve; or reject to keep it open |

## 5. What you should see

| After | In the worktree | On GitHub |
|---|---|---|
| design | `specs/<nnn>-<name>/` with `spec.md`, `plan.md`, `tasks.md`; `state/F0.json` with `spec_dir` | Nothing yet |
| build | The code and tests on `claudex-f0`; `state/F0.json` state `built` | Nothing yet |
| ship | `state/F0.json` state `reviewed`, then a terminal state | A PR from `claudex-f0` into `base_branch`, labelled `bengine` (`guard.agent_label`), body with the review and verifier results; your project's CI and the guard workflow running on it |

Terminal states in `state/F0.json`:

- `merged`: GitHub confirmed the PR merged at the pushed head into `base_branch`. Done.
- `pr-open`: the PR is open; `next` says why (not merged at the gate, or the merge wasn't confirmed).
- `pr-draft`: the review or the verifier didn't approve. The PR is a draft labelled `needs-owner`; label it `owner:accept` or `owner:rework`.

If a step fails, see [../OPERATIONS.md](../OPERATIONS.md) section 6 in the harness repository, or `CONTRACTS.md` here for each file's format.
