# claudex harness

A product-agnostic build engine: Claude Code orchestrates, Archon runs the workflow, Claude nodes write the spec, plan and review, Codex nodes build. Everything project-specific comes from one config file. Contracts are in [CONTRACTS.md](CONTRACTS.md). Version in [VERSION](VERSION).

- `archon/workflows/`: `claudex-design`, `claudex-build`, `claudex-ship`, `claudex-cifix`
- `scripts/`: checks runner, review pack, gap triage, impact rating, forge adapter, checkpoint, worktrees, Archon wrapper, secret guard, product-name check, self-test (`scripts/selftest.sh`)
- `hardening/CHECKLIST.md`: security items a HARDEN feature plans, builds, tests and is reviewed against (see CONTRACTS.md, HARDEN)
- `vendor/superpowers/`: pinned Superpowers skills (MIT), read by path
- `fixture/`: a dependency-free project the harness smoke-tests itself against (`CLAUDEX_CONFIG=harness/fixture/claudex.json`)
- `bootstrap.sh`: installs the tools the harness needs, pinned
- `install.sh`: copies the harness into another repo with a starter config (untested until the reuse phase)

Rules: no product names, paths or commands under `harness/` (`scripts/product-grep.sh` checks this in CI). Project steps go in hooks. Every harness feature is generic: anything that differs between projects (paths, commands, labels, actors, entry points, models) is read from the config, with a starter value in `templates/claudex.json`. The harness is meant to be extracted into its own repository.
