# Learnings

What this run taught, for the next run or for adopting the harness in another repo. Evidence is in `SIMULATION-REPORT.md` (claim IDs in brackets) and `verification/FINDINGS.md`. Opinions are tagged **judgement**.

## What held

- **The split works.** Claude designed, decided and reviewed; Codex built every feature; the orchestrator wrote no product code [C3][C26]. Claude cost for four features was $8.28, with Codex on the ChatGPT plan [C4].
- **Small, resumable workflows.** Design, build and ship as separate Archon workflows, each ending in a checkpoint, survived two machine restarts: `archon workflow resume` picked up from the last finished step [C18].
- **WebKit locally.** It caught a WebKit-only failure before CI, which had cost the all-Claude run 18.5 minutes in CI [C13].
- **One checks script for local and CI.** No feature PR failed CI [C14][C20].
- **The F0 smoke test.** Running the harness on a fixture first found 7 harness bugs before any real feature [C19].
- **Measured eval.** Model, tokens, cost and timing per step come from Archon's history, and CI results from the GitHub API [C21].
- **Owner gates for real risk.** Every sign-in and data-access decision on F4 was made by the owner, not simulated [C9].

## What broke

- **Idle cloud host.** The machine restarted when the session went idle and killed running builds [C18].
- **Keyword impact rule.** Substring matches ("accessible", "admin", "delete") sent four non-risky questions to the owner [C10].
- **Overlapping features.** F4 started before F3 merged: six-file conflict, colliding spec numbers, about 80 minutes to recover [C15][C24].
- **One review on high-tier work.** F4's first review approved an access gap that a later review caught [C16]. **Judgement:** high tier needs two reviews.
- **Codex outside Archon.** The one Codex run outside Archon (conflict resolution) couldn't commit or run browser tests in its sandbox [C15].
- **Report accuracy.** The verifier found 6 contradicted and 13 overstated claims, mostly loose wording and two wrong numbers. **Judgement:** write each claim straight from the evidence row, not from memory.

## Change before the next run

| # | Change | Why |
|---|---|---|
| 1 | Keep the orchestrator active while builds run (foreground waits), or run on an always-on host | Idle restarts killed builds |
| 2 | Impact rule: whole-word keywords, and a second check that may confirm Low with a logged reason | Four false Highs in four features |
| 3 | Add a `claudex-conflict` workflow; look up a feature's spec folder from its state, not folder order | Overlap cost about 80 minutes |
| 4 | Two reviews before a high-tier PR, one per model family | Second review caught an access gap |
| 5 | Gap-path smoke test in CI | The gap path was only proven on the fixture |

## Still open

- F4, PR #46: owner test pass; decide on GraphQL access, CSRF settings and sign-in timing before merging. Merging it closes gap #42.
- The baseline's first migration doesn't roll back (`DROP TABLE media`) [C25].
- PLAN.md Phase 4 (laptop replay on WSL) and Phase 5 (install the harness in a second repo) are not done.
