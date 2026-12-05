# Harness audit: correctness and portability

Date: 2026-12-05. Harness 0.3.0 audited, fixes released as 0.4.0.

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

## Open

- **No licence.** The harness has no LICENSE file. Choose one before publishing; `vendor/superpowers` is MIT and its licence must ship with it.
- **macOS not yet run in CI.** The local check only removed GNU tools from PATH; differences in BSD `sed`, `grep` and `date` are covered only when the macOS job runs.
- **`bootstrap.sh` is Linux x64 only** (apt, Linux binaries, `readlink -f`). On macOS, install the tools with Homebrew; `scripts/doctor.sh` lists what is missing.
- **Archon looks for skills at the git top level.** `archon validate` warns that `speckit-specify` and `speckit-clarify` are missing when the project is a subfolder (lab's layout), because Spec Kit installs them into the project folder. I don't know whether a real design run in a subfolder loads them; it needs one run to confirm.
- **CI templates use GNU tools** (`templates/ci.yml`, `dast.yml`: `mapfile`, `seq`, `sha256sum`). They run only on Ubuntu runners, so they were left as is.
- **No feature has run end to end in an installed copy** (F0 in a fresh project). The install test covers files, config, rendering and the self-test only.
- **Fixture values are lab's** (`simulation/claudex` branches in `fixture/claudex.json` and self-test assertions). They are test data and harmless, but read oddly in a standalone repo.
