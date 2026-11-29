# Spec Kit vs Superpowers for this orchestrator

Sources checked: Superpowers v7.0.2, read from the copy installed in this Claude Code session (its `plugin.json` says version 7.0.2, homepage `https://github.com/obra/superpowers`). I did not compare it with the repository's latest commit. Spec Kit evidence is the Claude run (`../orchestrator-sim-claude/`, specify-cli 1.4.6.dev0) and the Codex preflight (v1.4.5 tag). Nothing below was tested inside Archon with Superpowers; those cells are judgement.

## What each one is

- **Spec Kit:** a CLI (`specify`) that installs commands or skills into the agent's folder: constitution, specify, clarify, plan, tasks, implement, converge. It produces `spec.md`, `plan.md`, `tasks.md` per feature.
- **Superpowers:** a library of 15 markdown skills plus a session-start hook that tells the agent to use them. It has no CLI. Installs as a plugin for Claude Code, Codex and others. Its core flow is brainstorming → writing-plans → subagent-driven-development, with TDD, debugging, review and verification skills alongside.

## Skill by skill

| Superpowers skill | What it does | Fit with Archon | Use? |
|---|---|---|---|
| brainstorming | Asks the human one question at a time, then writes a design | Interactive by design, so not inside the engine. Fits upstream: you shape the feature with it in the daytime and save the result as a GitHub issue or markdown spec. | **Yes, daytime and interactive only** |
| writing-plans | Plan with exact files, interfaces, failing test first, "Global Constraints" and "Review Focus" sections, checkbox steps | Good. One headless node. The checkboxes make a natural `until` condition for Archon's implement loop. | **Yes**, replaces Spec Kit plan + tasks |
| test-driven-development | Red → green → refactor discipline | Prompt material for the Codex implement node | **Yes** |
| verification-before-completion | Don't claim done without running the check | Prompt material for implement and fix nodes | **Yes** |
| systematic-debugging | Root cause before fix | Prompt material for fix rounds and CI-fix | **Yes** |
| requesting-code-review | Reviewer template with base/head SHAs, severity levels | Merge its template into the review prompt | **Yes, the template only** |
| receiving-code-review | How to act on review feedback, push back when wrong | Prompt material for the address node | **Yes** |
| subagent-driven-development | Fresh implementer subagent per task, review after each task, final review | Overlaps Archon: it's an orchestrator inside one session. Per-task reviews add a fresh context each, so more tokens. Needs `multi_agent = true` in Codex's config. | **No.** Archon's loop plus one review per feature instead. |
| executing-plans | Inline execution of a plan | Overlaps Archon's loop | No |
| using-git-worktrees | Worktree per task | Archon already creates worktrees | No |
| finishing-a-development-branch | Merge, PR or discard choice | Archon gates plus the forge adapter | No |
| dispatching-parallel-agents | Parallel subagents | Not needed; features run in order | No |
| writing-skills, using-superpowers, diagnosing-superpowers | Meta skills | Not part of the pipeline | No |

## Side by side, on what matters here

| Criterion | Spec Kit | Superpowers | Evidence |
|---|---|---|---|
| Install reliability | CLI installed via `uv`; flags changed between versions (`--ai` removed); install failed in the Codex run because Git could not clone the repo | Markdown only. Vendor a pinned copy; nothing to install. | Claude run friction log; Codex `evidence/preflight/tooling.txt` [Certain] |
| Headless use | Works. Clarify needed a three-node split. Command names changed (hyphen). | Plan, TDD, debugging and review skills are headless. Brainstorming is not. | [Certain] for Spec Kit; [Likely] for Superpowers |
| Plan quality for a separate executor | `tasks.md` lists tasks; F4 had 50 | Exact files, interfaces and tests per task, plus Review Focus | [Likely]: I read the skill, didn't run it |
| Token cost | plan + tasks = 27% of metered cost in the Claude run | One plan step. Its plans are more detailed, so it may not be cheaper. | [Guessing]: measure |
| Same text for Claude and Codex | Separate installs per agent | One vendored copy, read by path from both | [Likely] |
| Fights Archon? | No. It's a set of commands. | Its session hook says "you must use skills" and its SDD skill wants to orchestrate. Don't load the plugin in Archon nodes; read only the chosen skill files. | [Likely] |
| Review support | `converge` checks spec vs code | Reviewer template with severity levels | [Certain] both exist |

## Recommendation

Hybrid for the first run [Likely]:

1. Spec Kit for the constitution, `specify` and the three-node `clarify`. They are proven and the clarify gate was the best human touchpoint.
2. Superpowers `writing-plans` instead of Spec Kit `plan` + `tasks`.
3. Superpowers TDD, verification, debugging and review text as prompt material in the Codex and review nodes.
4. Do not load Superpowers as a plugin inside Archon nodes. Its session-start hook and its orchestration skills would compete with Archon. Read the chosen `SKILL.md` files by path from a vendored, pinned copy.

At the F2 decision point, measure: did the Spec Kit spec and the Superpowers plan repeat each other? Were plan tokens lower or higher than Spec Kit's plan + tasks? If repetition is high, consider dropping Spec Kit `specify` and starting from the brainstormed brief. [Guessing which way it goes]

## Licence

Superpowers is MIT-licensed (`plugin.json`). Vendoring a copy with its licence file is allowed.
