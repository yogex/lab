# Eval scorecard

Every number is measured: Archon's run history, the GitHub REST API, the Playwright JSON report, Lighthouse. Missing values are N/A.

## Build engine, per feature

| Feature | Tier | PR | Merged | Archon runs | Steps | Fix rounds | Review rounds | Failed local checks | Failed CI runs | Active min | Wall min | Claude cost (USD) | First run clean | Clarify questions |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| F1 (#38) | normal | #43 | yes | 3 | 27 | 0 | 1 | 0 | 0 | 28.4 | 55.9 | 0.86 | yes | 4 |
| F2 (#39) | normal | #44 | yes | 3 | 29 | 1 | 1 | 1 | 0 | 35.1 | 44.3 | 0.88 | no | 5 |
| F3 (#40) | normal | #45 | yes | 3 | 27 | 0 | 1 | 0 | 0 | 35.7 | 210.2 | 0.83 | yes | 5 |
| F4 (#41) | high | #46 | yes | 7 | 59 | 2 | 4 | 1 | 0 | 168.0 | 668.5 | 6.71 | no | 4 |

## Tokens and cost by model

| Feature | Model | Steps | Input tokens | Output tokens | Cost (USD) |
|---|---|---|---|---|---|
| F1 | claude-haiku-5-5 | 1 | 9,122 | 793 | 0.00 |
| F1 | claude-sonnet-5-5 | 5 | 632,956 | 21,957 | 0.86 |
| F1 | gpt-6.2-sol | 1 | 8,721,171 | 41,428 | 0.00 (not billed per token) |
| F2 | claude-haiku-5-5 | 2 | 38,900 | 1,565 | 0.01 |
| F2 | claude-sonnet-5-5 | 5 | 702,410 | 26,322 | 0.88 |
| F2 | gpt-6.2-sol | 2 | 9,855,263 | 36,141 | 0.00 (not billed per token) |
| F3 | claude-haiku-5-5 | 1 | 9,515 | 1,090 | 0.00 |
| F3 | claude-sonnet-5-5 | 5 | 689,283 | 27,764 | 0.83 |
| F3 | gpt-6.2-sol | 1 | 11,329,312 | 26,481 | 0.00 (not billed per token) |
| F4 | claude-haiku-5-5 | 3 | 63,640 | 2,930 | 0.01 |
| F4 | claude-opus-5-5 | 8 | 2,506,735 | 96,305 | 6.70 |
| F4 | gpt-6.2-sol | 4 | 23,426,754 | 84,156 | 0.00 (not billed per token) |

## Journeys (Playwright, against a production build of the integration branch)

Passed 308, failed 0, flaky 0, skipped 0.

## Lighthouse

| Page | Form | Performance | Accessibility | Best practices |
|---|---|---|---|---|
| / | mobile | 99 | 100 | 96 |
| / | desktop | 100 | 100 | 96 |
| /calendar | mobile | 99 | 100 | 96 |
| /calendar | desktop | 100 | 100 | 96 |
