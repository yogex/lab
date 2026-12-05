# claudex-harness

A build engine for features in any git repository. Claude Code shapes and orchestrates, Archon runs the workflows and gates, Claude nodes write specs, plans and reviews, and Codex nodes build. A project installs a copy and configures it with one file, `project/claudex.json`.

What the engine does inside is in [harness/README.md](harness/README.md). The commands below run from the root of this repository.

## Test

```sh
tests/run-all.sh
```

It runs the tool check, the self-test, the install test, the extraction test, shellcheck and `archon validate`. With `CLAUDEX_STRICT=1`, a missing shellcheck, Archon or git-filter-repo fails the run instead of skipping. On macOS install the newer tools first: `brew install bash coreutils jq shellcheck git-filter-repo`.

## Install into a project

Use a tagged release, so the project runs a known version:

```sh
git clone --branch v<version> <this repository's URL> claudex-harness
claudex-harness/harness/install.sh <path to the project folder in your repo>
```

The project folder can be the repo root or a subfolder. Install writes the starter files that are missing and never overwrites them. Re-run it from a newer tag to upgrade; if the new version can't render with your config, nothing is replaced. Add `--no-speckit` to skip Spec Kit.

Then follow [harness/FIRST-FEATURE.md](harness/FIRST-FEATURE.md): the minimal config, a brief, and one feature from design to a reviewed PR.

## Layout

- `harness/`: the engine. `harness/install.sh` copies it into a project.
- `tests/install.sh`: installs into scratch git repos and checks the result (24 cases).
- `tests/extract.sh`: checks `extract.sh` on a lab-shaped fixture repo, or on the real lab repo when given its path.
- `tests/run-all.sh`: every test in one run, used by CI.
- `.github/workflows/ci.yml`: CI on Ubuntu 24.04 and macOS 15.
- [DESIGN.md](DESIGN.md): the harness as a product: packaging, config boundary, portability, testing, CI, releases, decisions.
- [OPERATIONS.md](OPERATIONS.md): roles, setup, a feature's path, watching runs, failures, releasing.
- [AUDIT.md](AUDIT.md): what was checked for correctness and portability, what was fixed, what is still open.
- `extract.sh` and [EXTRACT.md](EXTRACT.md): how this repository was made from lab, with history.

## While staged in lab (yogex/lab only)

Until the split, this folder lives at `claudex-harness/` in lab, and the commands above run from there (`cd claudex-harness`). GitHub ignores `.github/workflows/ci.yml` in a subfolder; lab runs the same tests from `/.github/workflows/claudex-harness.yml`.

`orchestrator-sim-claudex/harness/` is an install of `claudex-harness/harness/`, not a second source. To change the harness, edit `claudex-harness/harness/`, then refresh the copy from lab's root:

```sh
claudex-harness/harness/install.sh orchestrator-sim-claudex
```

The install keeps lab's `project/`, `AGENTS.md` and CI files. The `pinned` job in `claudex-harness.yml` fails when the copy differs from the source.
