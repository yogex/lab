# claudex-harness

The claudex build engine, staged here before it moves to its own repository. This folder is laid out as that repository's root, so paths such as `harness/scripts/checks.sh` stay the same after extraction.

What the harness does, and how to use it in a project, is in [harness/README.md](harness/README.md).

## Layout

- `harness/`: the engine. `harness/install.sh` copies it into a project.
- `tests/install.sh`: installs into scratch git repos and checks the result (24 cases).
- `tests/run-all.sh`: runs the tool check, `harness/scripts/selftest.sh`, the install test, shellcheck and `archon validate`. With `CLAUDEX_STRICT=1`, a missing shellcheck or Archon fails the run instead of skipping.
- `.github/workflows/ci.yml`: CI for the extracted repository. GitHub ignores it while it sits in this subfolder; lab runs the same tests from `/.github/workflows/claudex-harness.yml`.
- [DESIGN.md](DESIGN.md): system design of the harness as a product: packaging, config boundary, portability, testing, CI, releases, decisions.
- [OPERATIONS.md](OPERATIONS.md): operational model: roles, setup, a feature's path, watching runs, failures, releasing.
- `extract.sh` and [EXTRACT.md](EXTRACT.md): how to make the standalone repository, with history.
- [AUDIT.md](AUDIT.md): what was checked for correctness and portability, what was fixed, what is still open.

## Testing

```sh
claudex-harness/tests/run-all.sh
```

CI runs it on Ubuntu 24.04 and macOS 15. On macOS install the newer tools first: `brew install bash coreutils jq shellcheck`.

## How lab uses it

`orchestrator-sim-claudex/harness/` is an install of this folder's `harness/`, not a second source. To change the harness, edit `claudex-harness/harness/`, then refresh the copy:

```sh
claudex-harness/harness/install.sh orchestrator-sim-claudex
```

The install keeps lab's `project/`, `AGENTS.md` and CI files. The `pinned` job in `claudex-harness.yml` fails when the copy differs from the source.
