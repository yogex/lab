# Evidence ledger

Every claim in SIMULATION-REPORT.md has a row here. Paths are relative to the repo root. Archon run IDs can be inspected with `archon workflow get <id> --verbose` on the machine that ran them; exported copies of the run records are under `evidence/archon/`.

| # | Claim | Evidence |
|---|---|---|
| 1 | Codex authentication recovered. The scratch build passed after an ESM fix and startup failed on the missing SQLite table. The run stopped at preflight. | [Codex preflight archive](evidence/archive/codex-preflight.md), [NO-GO update](https://github.com/yogex/lab/issues/3#issuecomment-7255791297) |
| 2 | Codex tool setup, Gitleaks fixture, Archon Mode A probes, fresh-process verification smoke test and simulated gate decision | [Codex preflight archive](evidence/archive/codex-preflight.md), [redacted log](evidence/archive/redacted-run-log.txt) |
| 3 | Claude tool setup, preflight overrides and verifier smoke test | [Claude preflight](PREFLIGHT.md) |
| 4 | Claude feature merge status, review results, harness retries and quota interruption | [PR #9](https://github.com/yogex/lab/pull/9), [PR #10](https://github.com/yogex/lab/pull/10), [PR #11](https://github.com/yogex/lab/pull/11), [PR #13](https://github.com/yogex/lab/pull/13), [run index](evidence/archon/runs/index.csv), [friction log](evidence/friction-log.md), [F4 review](evidence/review/f4-review.json.txt) |
| 5 | WebKit flake surfaced after green PR CI and earlier harness CI log exposed a generated value | [WebKit evidence](evidence/ci/flaky-webkit.txt), [CI run index](eval/ci-runs.json) |
| 6 | Eval attempts included a stale script checkout. No final scorecard or independent findings were present at archive review. | [Run list](evidence/runs/run-ids.txt), [friction log](evidence/friction-log.md), branch snapshot immediately before this archive |
| 7 | Recommendations and phone feasibility are analysis based on runtime and CI evidence | [Codex preflight archive](evidence/archive/codex-preflight.md), [friction log](evidence/friction-log.md), [simulated decisions](decisions/SIMULATED.md) |
