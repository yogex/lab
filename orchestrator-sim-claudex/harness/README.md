# claudex harness

A product-agnostic build engine: Claude Code orchestrates, Archon runs the workflow, Claude nodes write the spec, plan and review, Codex nodes build. Everything project-specific comes from one config file. Contracts are in [CONTRACTS.md](CONTRACTS.md). Version in [VERSION](VERSION).

- `archon/workflows/`: `claudex-design`, `claudex-build`, `claudex-ship`, `claudex-cifix`
- `scripts/`: checks runner, review pack, gap triage, impact rating, forge adapter (including owner decisions), checkpoint, worktrees (refuse to stack on an undecided draft), verifier (`verify-claims.sh`, `verify-base.sh`, `judge-pack.sh`, `verify-gate.sh`; see CONTRACTS.md, Verifier), owner nudges (`nudge.sh`), Archon wrapper, secret guard, product-name check, self-test (`scripts/selftest.sh`)
- `hardening/CHECKLIST.md`: security items a HARDEN feature plans, builds, tests and is reviewed against (see CONTRACTS.md, HARDEN)
- `vendor/superpowers/`: pinned Superpowers skills (MIT), read by path
- `fixture/`: a dependency-free project the harness smoke-tests itself against (`CLAUDEX_CONFIG=harness/fixture/claudex.json`)
- `bootstrap.sh`: installs the tools the harness needs, pinned
- `install.sh`: copies the harness into another repo with a starter config (untested until the reuse phase)

Needs `git`, `jq`, `python3` and `node` on the machine that runs it.

Rules: no product names, paths or commands under `harness/` (`scripts/product-grep.sh` checks this in CI). Project steps go in hooks.
