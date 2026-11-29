# Codex simulation scorecard

Mode B. Archon ran the workflows, gates and checks. Codex handled the Mode B work.

Integrated browser check attempts with expected result: 4.
Integrated failed and flaky attempts: 0 and 0.
Integrated product journeys: 0 of 0. The baseline smoke test is excluded from this count.

| Feature | Issue | PR | Merged | Workflow runs | Local failures | CI failures | Result |
|---|---|---|---|---|---|---|---|
| F1 | 28 | N/A | False | 6 | 2 | 0 | Green local candidate; fresh review unavailable |
| F2 | 29 | N/A | False | 1 | 0 | 0 | Dependency blocked at spec approval |
| F3 | 30 | N/A | False | 1 | 0 | 0 | Dependency blocked at spec approval |
| F4 | 31 | N/A | False | 1 | 0 | 0 | Parked at the high-impact gate before specification approval |

Lighthouse at the integrated homepage: [{'page': '/', 'form': 'mobile', 'perf': 0.97, 'a11y': 1}].
Archon active minutes exclude wait nodes. End-to-end feature wall minutes include gaps.
Unavailable measurements are N/A in the scorecard and null in METRICS.json.
