# Evidence ledger

Paths are relative to this folder. Claude results come from the referenced master revision.

| Claim | Statement | Evidence |
|---|---|---|
| C1 | Updated brief and G1 result, Codex assist fallback, tool versions and lock | [Updated preflight](PREFLIGHT.md), [Auth and Archon](evidence/preflight-rerun/auth-and-archon.txt), [Live probes](evidence/preflight-rerun/live.txt), [Master brief](https://github.com/yogex/lab/blob/ea83947350278b3149e28dad0926c05607d6d8c4/orchestrator-sim-codex/INSTRUCTIONS.md) |
| C2 | Green F1 candidate, exact-head restricted review failed, no PR | [Outcome](evidence/f1/outcome.txt), [Local verdict](evidence/f1/local-verdict.json), [Feature branch](https://github.com/yogex/lab/tree/simulation/codex-f1-28), [F1 issue](https://github.com/yogex/lab/issues/28) |
| C3 | F1 failures, two fixes, final categories and Playwright results | [Attempt 1](evidence/f1/check-1.json), [Attempt 2](evidence/f1/check-2.json), [Attempt 3](evidence/f1/check-3.json), [Fix records](evidence/f1/fix-rounds.json), [Playwright stats](evidence/f1/playwright-stats.json), [Locator diff](https://github.com/yogex/lab/commit/75dcead66b8590f5dcd71c8582a5d210dfff76c4) |
| C4 | Local Chromium, local native dependency gap and successful CI WebKit smoke | [Browser probe](evidence/preflight/payload-and-browsers.txt), [Terminal Actions response](evidence/preflight-rerun/actions-result.json), [Successful WebKit step](evidence/preflight-rerun/actions-jobs.json) |
| C5 | F2 and F3 reached the spec dependency gate, with published spec branches | [Feature registry](evidence/g3/feature-registry.json), [Checkpoint](CHECKPOINT.md), [F2](https://github.com/yogex/lab/issues/29), [F3](https://github.com/yogex/lab/issues/30) |
| C6 | F4 high-impact park and unavailable evidence | [Pending decision](decisions/PENDING.md), [Feature registry](evidence/g3/feature-registry.json), [F4](https://github.com/yogex/lab/issues/31) |
| C7 | Archon completed the integrated evaluation and published the baseline-only scorecard | [Live eval](evidence/eval/live.txt), [Integrated checks](eval/integrated-checks.json), [Scorecard](eval/SCORECARD.md), [Metrics](eval/METRICS.json), [Scorecard issue](https://github.com/yogex/lab/issues/32) |
| C8 | Pinned app stack and dependency versions | [App manifest](todo-cal/package.json), [Lockfile](todo-cal/package-lock.json) |
| C9 | Local baseline green, rehearsal control flow and actual checkpoint resume | [Baseline checks](evidence/harness/baseline-checks.json), [Stubbed rehearsal](evidence/harness/rehearsal.tsv), [Checkpoint](CHECKPOINT.md) |
| C10 | Desktop and phone screenshots, source heads and replay | [Capture script](scripts/render-proof.sh), [Browser script](scripts/screenshots.mjs), [Screenshot manifest](screenshots/SHA256SUMS), [Provenance](screenshots/README.md) |
| C11 | Independent verifier pending, original lock rechecked | [Auth and subagent readiness](evidence/preflight-rerun/auth-and-archon.txt), [Lock](verification/VERIFIER_PROMPT.md), [Verifier attempt](evidence/verification-attempt.txt) |
| C12 | Answered decisions and impact counts | [Simulated decisions](decisions/SIMULATED.md), [Parked decision](decisions/PENDING.md), [Metrics](eval/METRICS.json) |
| C13 | Tool-restricted review, test list and exact-head gates | [Review scope](evidence/f1/review-scope.json), [Engine](scripts/engine.py), [Ship workflow](.archon/workflows/codex-ship.yaml) |
| C14 | Activity and wall timing, usage and roles | [Run history](eval/archon-runs.json), [Feature metrics](eval/METRICS.json), [Usage](USAGE.md), [Local check durations](evidence/f1/check-1.json) |
| C15 | Claude comparison and limits | [Claude README](https://github.com/yogex/lab/blob/ea83947350278b3149e28dad0926c05607d6d8c4/orchestrator-sim-claude/README.md), [Claude scorecard](https://github.com/yogex/lab/blob/ea83947350278b3149e28dad0926c05607d6d8c4/orchestrator-sim-claude/eval/SCORECARD.md) |
| C16 | Redacted scans, scratch and probe cleanup | [Cleanup evidence](evidence/cleanup.txt), [Checkpoint](CHECKPOINT.md), [G1 run](PREFLIGHT.md) |
