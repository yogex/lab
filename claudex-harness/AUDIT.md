# Harness audit: correctness and portability

Date: 2026-12-05. Harness 0.3.0 audited, fixes released as 0.4.0. The owner's review of PR #72 found ten more; nine are fixed in 0.5.0, one is open. Its second review found four more, also fixed (rows 23–26). The release rehearsal's live run found two more (rows 27–28).

Method: read every script and workflow template; ran the self-test and fixture checks from a copy outside any repo; installed into scratch repos; ran shellcheck; ran the tests with GNU-only tools (`timeout`, `sha256sum`, `realpath`, `setsid`, `seq`, `readlink`) removed from PATH; validated the rendered workflows with Archon 0.17.1.

## Fixed in 0.4.0

| # | Finding | Effect before the fix | Fix |
|---|---|---|---|
| 1 | `templates/claudex.json` was a copy of the fixture config | An install ran the fixture's npm checks against the new project, with fixture lockfile and branch values | Starter config has no checks, no lockfiles, `app_dir "."`; `install.sh` fills `project` and `base_branch` |
| 2 | An empty `checks[]` passed `checks.sh` | Fail-open: only guard and secrets ran | `checks.sh` exits 2 with "config has no checks" |
| 3 | `install.sh` called `specify` with no check | Without Spec Kit it failed after replacing `harness/`, leaving a half install | Preflight for bash 4, git, jq, python3, git repo and Spec Kit before any change; `--no-speckit` |
| 4 | `install.sh` copied `fixture/node_modules` when present | Large, useless copy | Removed after copy |
| 5 | GNU-only tools: `realpath --relative-to` (judge-pack, verify-base, verify-claims), `sha256sum` (threat-model, verify-gate, ship workflow), `timeout` (run.sh, verify-base, lighthouse), `seq` (checks, lighthouse), `sort -V` (gaps), `xargs -d` (tests-first), `setsid` (lighthouse) | Scripts fail on macOS. With BSD `seq`, `seq 0 -1` counts down instead of printing nothing [from memory, not tested on macOS] | `lib.sh` helpers `relpath`, `sha256`, a `gtimeout` fallback; bash loops; numeric sort by hand; `mapfile`; `os.setsid` via python3 |
| 6 | `wc -l` output used in a path (`ship.yaml`, `checks/round-$n`) and as JSON (`review-pack.sh`) | macOS pads `wc` output with spaces, so the path would be `round-       1` | Wrapped in `$(( ))` |
| 7 | `\s` and `\b` in grep patterns (build and design workflows, threat-model) | Not POSIX; behaviour depends on the grep build | `[[:space:]]` and `grep -w` |
| 8 | The tree fingerprint was computed in two places (`ship.yaml`, `verify-gate.sh`) | A change to one would make every judge run look tampered with | One script, `scripts/tree-print.sh` |
| 9 | `lighthouse.sh` ran `pkill -f next-server` | A product name inside the harness; `product-grep.sh` did not catch it | Removed; the server's process group is killed instead |
| 10 | A trailing shellcheck directive in `tests-first.sh` | shellcheck parse errors hid any real finding in that file | Directive on its own line; shellcheck at warning level is clean |
| 11 | Bash 3.2 (macOS default) gave obscure `mapfile` errors | Hard to diagnose | `lib.sh`, `install.sh` and `doctor.sh` say "needs bash 4" |
| 12 | Lab's `project/claudex.json` had no `models.verify` | `render.sh` refused to render | Added with the starter values |
| 13 | No harness CI beyond the self-test on Linux | Portability and lint regressions went unseen | `tests/run-all.sh` on Ubuntu and macOS, shellcheck, `archon validate`, install test, pinned-copy check |

## Fixed in 0.5.0 (owner's review of PR #72)

| # | Finding | Effect before the fix | Fix | Test |
|---|---|---|---|---|
| 14 | Worktree path was `../.claudex-wt/<id>` | Two products with an `F1` shared one worktree; a build could push to the wrong product | Path keyed by the Git common directory and project path; reuse checks repository and branch (exit 6); a failed `worktree add` fails | Two sibling repos, same `F1`; foreign folder refused; bad ref fails |
| 15 | Dependency checkpoint read from the caller's `state/` | A `pr-draft` checkpoint committed on the dependency's branch was invisible, so dependent work started | Read from `origin/<from>`, then `<from>` | Draft committed only on `claudex-f1` blocks F2 with exit 5 |
| 16 | `checkpoint.sh` ignored a failed commit | Exit 0 with HEAD unchanged; a fresh checkout had no record | Fails on a failed add or commit; checks the file in HEAD; the same transition twice is a no-op success | Rejecting pre-commit hook; repeat transition |
| 17 | `merged` came from the gate answer | A failed or queued merge was recorded as merged | `merge` pins the pushed head; `merged` only after `pr-merged` confirms head and base, else `pr-open` | Head and base mismatch refused |
| 18 | `install.sh` replaced `harness/` before rendering | A config the new version can't render left a new VERSION and no workflows | New engine staged and rendered into a scratch folder first; on failure nothing changes | Upgrade to a version that can't render keeps VERSION and workflows |
| 19 | Tests-first merge accepted any non-agent login | With `agent_logins` empty, any collaborator's merge counted | Only `owner` or `tests_first.approvers`, into the expected base; same rule in `guard.sh ci` | Collaborator refused (gate and guard); listed approver counted; wrong base refused |
| 20 | Gap rating saw a path and a count | A costly choice could be delegated on a keyword miss | Rating gets the validated gap (`gaps.sh show`); pricing, billing, legal and customer promises named as High; an invalid gap is parked | `gaps.sh show` valid and invalid. The model's rating itself is not tested offline |
| 21 | Metrics grouped every run on the machine by feature ID | Two products' `F1` merged into one scorecard | Filter by `working_path`; keys `<project>:<id>` | Two products' runs in one database |
| 22 | No ignore rules in an existing repo | `git add .` staged rendered workflows and `state/forge/` | Managed `.gitignore` block, added once | `git check-ignore` after install and reinstall |
| 23 | Dependency checkpoint read from `origin/<from>` while the branch was created from `<from>` (second review) | With a failed push, origin said `reviewed` while the local branch, which the new feature started from, said `pr-draft` | Resolve `<from>` once; read the checkpoint at that commit; create the branch there | Divergent local and origin state |
| 24 | Standalone CI skipped Markdown-only changes | An edit to `hardening/CHECKLIST.md` or a vendored `SKILL.md` changes agent behaviour untested | No paths filter | — |
| 25 | `extract.sh` cloned lab's tags; EXTRACT.md said push `--tags` | Lab tags would be published in the new repo | `--no-tags` clone; fails if any ref but the branch is left; tags pushed one by name | `tests/extract.sh` fixture with a lab tag and a second branch |
| 26 | README's test command pointed into `claudex-harness/` | Wrong from the extracted repo's root | Standalone commands first; lab section scoped; `harness/FIRST-FEATURE.md` walkthrough | — |
| 27 | `spec.sh snapshot` ran `ls` under `pipefail` (found by the first live run in a fresh consumer) | Before a project's first spec folder exists, the design workflow's first node failed with exit 2 and no message. Lab always had `specs/`, so no lab run hit it | Glob loop; a missing folder is an empty list | Snapshot with no spec folder |
| 28 | PR title was the brief's second line, which no document mentioned (found by the same live run) | A brief written from the issue template gave an empty PR title | Documented in CONTRACTS.md and the issue template; a blank line or heading falls back to `<id> (issue #<n>)` | Three title cases |

Also: `render.sh` renders into a scratch folder and swaps, so a failed render keeps the previous workflows (tested).

## Open

- **The 2b judge is not read-only at run time (review finding, P1).** Archon's Codex provider runs with full access [from the review, not checked here], and `tree-print.sh` hashes only HEAD and `git status`, so it can't attest to file contents or protect the evidence folder. Treat the fingerprint as a diagnostic. Proposal: run the judge on a read-only copy of the tree and evidence pack, return its verdict through a separate file the harness reads, and run it without `GH_TOKEN` or forge credentials. Not built yet; it needs a check of what Archon's Codex node allows.

- **No licence.** The harness has no LICENSE file. Choose one before publishing; `vendor/superpowers` is MIT and its licence must ship with it.
- **macOS not yet run in CI.** The local check only removed GNU tools from PATH; differences in BSD `sed`, `grep` and `date` are covered only when the macOS job runs.
- **`bootstrap.sh` is Linux x64 only** (apt, Linux binaries, `readlink -f`). On macOS, install the tools with Homebrew; `scripts/doctor.sh` lists what is missing.
- **Archon looks for skills at the git top level.** `archon validate` warns that `speckit-specify` and `speckit-clarify` are missing when the project is a subfolder (lab's layout), because Spec Kit installs them into the project folder. I don't know whether a real design run in a subfolder loads them; it needs one run to confirm.
- **CI templates use GNU tools** (`templates/ci.yml`, `dast.yml`: `mapfile`, `seq`, `sha256sum`). They run only on Ubuntu runners, so they were left as is.
- **The PR path hasn't run in a fresh install.** F0 ran design, build and ship with real models in a fresh consumer installed from a candidate tag (2026-12-05); with no GitHub remote, the PR, CI and merge were not exercised. It found rows 27 and 28. A GitHub-hosted consumer is still needed for the PR, CI, guard workflow and confirmed merge.
- **Fixture values are lab's** (`simulation/claudex` branches in `fixture/claudex.json` and self-test assertions). They are test data and harmless, but read oddly in a standalone repo.
