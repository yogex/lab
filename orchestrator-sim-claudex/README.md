# orchestrator-sim-claudex

Design and plan for an SDLC orchestrator where Claude Code designs, decides and orchestrates, and Codex CLI does the token-heavy work. Archon runs the workflows, gates, checks and worktrees. It's built to run in a Claude Code cloud environment first and on a WSL2 laptop later.

Status: design and run brief. Nothing here has been built or run yet.

## Files

- [INSTRUCTIONS.md](INSTRUCTIONS.md): the brief for the claudex simulation run. Part A (preflight and harness) is attended; Part B (features, eval, report) runs overnight.
- [DESIGN.md](DESIGN.md): the role split, where the money went in the Claude run, architecture, cost controls, reliability rules, cloud vs laptop, gates, success measures, open questions.
- [SKILLS-EVAL.md](SKILLS-EVAL.md): Spec Kit vs Superpowers, skill by skill, and which to use where.
- [PLAN.md](PLAN.md): five phases from bootstrap to laptop replay, each with an exit check.

## Inputs

- `../orchestrator-sim-claude/`: the finished Claude run (report, Archon history, workflows, friction log).
- Branches `simulation/codex-blocked` and `simulation/codex`: two Codex preflights that stopped at NO-GO.
- Superpowers v7.0.2 (installed copy, not checked against the repository's latest commit).

Paths in these files are relative to this folder.
