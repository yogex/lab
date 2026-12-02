# claudex harness

A product-agnostic build engine: Claude Code orchestrates, Archon runs the workflow, Claude nodes write the spec, plan and review, Codex nodes build. Everything project-specific comes from one config file. Design (as built, and what is not built yet) is in [DESIGN.md](DESIGN.md). Contracts are in [CONTRACTS.md](CONTRACTS.md). Version in [VERSION](VERSION).

- `archon/templates/`: `design`, `build`, `ship`, `cifix`, `eval`, rendered per tier into `.archon/workflows/claudex-<name>-<tier>.yaml` by `scripts/render.sh`
- `scripts/`: checks runner, review pack, gap triage, impact rating, forge adapter, checkpoint, worktrees, Archon wrapper, template rendering, eval engine, secret guard, product-name check, self-test (`scripts/selftest.sh`)
- `hardening/CHECKLIST.md`: security items a HARDEN feature plans, builds, tests and is reviewed against (see CONTRACTS.md, HARDEN)
- `vendor/superpowers/`: pinned Superpowers skills (MIT), read by path
- `fixture/`: a dependency-free project the harness smoke-tests itself against (`CLAUDEX_CONFIG=harness/fixture/claudex.json`)
- `bootstrap.sh`: installs the tools the harness needs, pinned
- `install.sh`: copies the harness into another repo with a starter config (untested; see DESIGN.md section 11)

Rules: no product names, paths or commands under `harness/` (`scripts/product-grep.sh` checks this in CI). Project steps go in hooks.
