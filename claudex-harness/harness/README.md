# claudex harness

A product-agnostic build engine: Claude Code orchestrates, Archon runs the workflow, Claude nodes write the spec, plan and review, Codex nodes build. Everything project-specific comes from one config file. Design (as built, and what is not built yet) is in [DESIGN.md](DESIGN.md). Contracts are in [CONTRACTS.md](CONTRACTS.md). Version in [VERSION](VERSION).

- `archon/templates/`: `design`, `build`, `ship`, `cifix`, `eval`; `scripts/render.sh` renders them into `<project>/.archon/workflows/claudex-<name>-<tier>.yaml`
- `scripts/`: checks runner, review pack, spec folder lookup (`spec.sh`), gap triage, impact rating, forge adapter (including owner decisions), checkpoint, worktrees (refuse to stack on an undecided draft), verifier (`verify-claims.sh`, `verify-base.sh`, `judge-pack.sh`, `verify-gate.sh`; see CONTRACTS.md, Verifier), owner nudges (`nudge.sh`), Archon wrapper, template rendering, eval engine, secret guard, product-name check, self-test (`scripts/selftest.sh`)
- `hardening/CHECKLIST.md`: security items a HARDEN feature plans, builds, tests and is reviewed against (see CONTRACTS.md, HARDEN)
- `vendor/superpowers/`: pinned Superpowers skills (MIT), read by path
- `fixture/`: a dependency-free project the harness smoke-tests itself against (`CLAUDEX_CONFIG=harness/fixture/claudex.json`)
- `bootstrap.sh`: installs the tools the harness needs, pinned
- `install.sh <folder>`: copies the harness into a folder of another git repo and writes the starter files that are missing: `project/claudex.json`, `project/ISSUE_TEMPLATE.md`, `AGENTS.md`, `CLAUDE.md`, `.archon/`, `.gitignore`, the CI workflows at the repo's top level (checks, guard and DAST, rendered by `scripts/ci-render.sh` from `templates/ci.yml`, `guard.yml`, `dast.yml` and the config's `ci` section; project steps go in `project/hooks/ci-setup.sh`, `ci-serve.sh` and `ci-report.sh`, see CONTRACTS.md), and Spec Kit. Then it renders the workflows. Re-run it to upgrade `harness/`. Tested by installing into an empty scratch repo; F0 has not been run in an installed copy (see DESIGN.md section 11)

Needs `git`, `jq`, `python3` and `node` on the machine that runs it.

Rules: no product names, paths or commands under `harness/` (`scripts/product-grep.sh` checks this in CI). Project steps go in hooks. Every harness feature is generic: anything that differs between projects (paths, commands, labels, actors, entry points, models) is read from the config, with a starter value in `templates/claudex.json`. The harness is meant to be extracted into its own repository.
