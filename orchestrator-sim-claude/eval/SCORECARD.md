# Eval scorecard

Generated 2026-11-29T09:53:08.080Z by `.archon/workflows/bengine/eval.yaml` (Archon run `c70e1eeb-16fb-406b-b83b-f8ae51514b97`).
Source: Archon run history `/root/.archon/archon.db` (workflow `bengine-build,bengine-ship,bengine-cifix`), run artifacts, Playwright JSON report, Lighthouse JSON. All numbers are measured; none are estimates.

## Playwright journeys (against a local production build of `simulation/claude`)

Totals: expected (passed) 160, unexpected (failed) 0, flaky 0, skipped 0; duration 58.2s. Projects: desktop (Desktop Chrome) and phone (Pixel 7, Chromium); WebKit runs only in CI.

| Spec file | Project | Tests | Passed | Seconds |
|---|---|---|---|---|
| calendar.spec.ts | desktop | 23 | 23 | 7.1 |
| calendar.spec.ts | phone | 23 | 23 | 7.2 |
| journey.spec.ts | desktop | 3 | 3 | 1.6 |
| journey.spec.ts | phone | 3 | 3 | 1.8 |
| layout.spec.ts | desktop | 15 | 15 | 6.4 |
| layout.spec.ts | phone | 15 | 15 | 6.8 |
| smoke.spec.ts | desktop | 1 | 1 | 0.2 |
| smoke.spec.ts | phone | 1 | 1 | 0.2 |
| todos.spec.ts | desktop | 38 | 38 | 9.5 |
| todos.spec.ts | phone | 38 | 38 | 9.6 |

No failing tests.

## Lighthouse

| Page | Form factor | Performance | Accessibility | Best practices |
|---|---|---|---|---|
| http://localhost:3300/ | desktop | 100 | 100 | 96 |
| http://localhost:3300/ | mobile | 95 | 100 | 96 |
| http://localhost:3300/calendar | desktop | 100 | 95 | 96 |
| http://localhost:3300/calendar | mobile | 98 | 95 | 96 |

## Build engine, per feature (from Archon run history)

One row per Archon run. A feature can need several runs: a harness failure, or `bengine-ship` re-running only the checks/review/PR tail.

Wall time includes gate waits and pauses (F3 includes a 3.5 h provider usage-limit pause). Active time = sum of non-gate step durations.

| Feature | Run | Workflow | Status | Steps run | Implement iterations | Fix rounds | Review rounds | Failed local checks (all rounds) | Active (min) | Wall (min) | Agent cost (USD) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| #5 F1: Todo collection; list, add, complete, delete | `eb22e1c0` | bengine-build | failed | 0 | 0 | 0 | 0 | none | 0.0 | 0.1 | 0.00 |
| #5 F1: Todo collection; list, add, complete, delete | `70d1be12` | bengine-build | failed | 0 | 0 | 0 | 0 | none | 0.0 | 0.1 | 0.00 |
| #5 F1: Todo collection; list, add, complete, delete | `1e299a9e` | bengine-build | cancelled | 11 | 1 | 0 | 0 | none | 15.8 | 16.6 | 3.46 |
| #5 F1: Todo collection; list, add, complete, delete | `b63f4cf5` | bengine-ship | completed | 11 | 0 | 0 | 2 | none | 4.1 | 7.8 | 1.67 |
| #6 F2: Due dates and a month calendar view | `2c1c1235` | bengine-build | cancelled | 14 | 1 | 0 | 1 | none | 25.3 | 26.0 | 5.18 |
| #6 F2: Due dates and a month calendar view | `47c9c76c` | bengine-ship | completed | 8 | 0 | 0 | 1 | none | 1.4 | 7.0 | 0.56 |
| #7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes | `c14a9d76` | bengine-build | completed | 17 | 1 | 0 | 1 | none | 23.6 | 250.5 | 5.70 |
| #7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes | `2046e217` | bengine-cifix | cancelled | 0 | 0 | 0 | 0 | none | 0.0 | 0.1 | 0.00 |
| #7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes | `e70cc8cf` | bengine-cifix | completed | 4 | 0 | 1 | 0 | none | 5.3 | 9.6 | 0.35 |
| #7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes | `223590aa` | bengine-ship | completed | 8 | 0 | 0 | 1 | none | 1.9 | 2.6 | 0.58 |
| #8 F4: Sign-in with Payload users; each user sees only their own todos | `c5ed186e` | bengine-build | completed | 17 | 1 | 0 | 1 | none | 40.2 | 48.2 | 7.79 |

### Totals per feature

| Feature | Runs | Steps run | Fix rounds | Failed local check runs | Active (min) | Agent cost (USD) |
|---|---|---|---|---|---|---|
| #5 F1: Todo collection; list, add, complete, delete | 4 | 22 | 0 | 0 | 19.9 | 5.13 |
| #6 F2: Due dates and a month calendar view | 2 | 22 | 0 | 0 | 26.7 | 5.74 |
| #7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes | 4 | 29 | 1 | 0 | 30.8 | 6.63 |
| #8 F4: Sign-in with Payload users; each user sees only their own todos | 1 | 17 | 0 | 0 | 40.2 | 7.79 |

### GitHub CI runs per PR (operator-supplied `ci-runs.json`; Archon cannot read CI)

| Feature | PR | CI run | Head | Conclusion | Note |
|---|---|---|---|---|---|
| harness | #4 | [46220496099](https://github.com/yogex/lab/actions/runs/46220496099) | 0e48f29 | success | PAYLOAD_SECRET visible in log; masked in next commit |
| harness | #4 | [46220674571](https://github.com/yogex/lab/actions/runs/46220674571) | ffa923e | success | merged |
| F1 #5 | #9 | [46222576791](https://github.com/yogex/lab/actions/runs/46222576791) | b29d594 | success | merged |
| F2 #6 | #10 | [46224921621](https://github.com/yogex/lab/actions/runs/46224921621) | ca6ed87 | success | merged; contained a flaky WebKit test |
| F3 #7 | #11 | [46242936835](https://github.com/yogex/lab/actions/runs/46242936835) | 140d4df | failure | e2e phone-webkit only; detail not in log |
| harness | #12 | [46243273806](https://github.com/yogex/lab/actions/runs/46243273806) | 9879524 | failure | flaky F2 WebKit test (1 failed / 185 passed) |
| harness | #12 | [46243310743](https://github.com/yogex/lab/actions/runs/46243310743) | bcb630c | success | same app code as the failure above; merged |
| F3 #7 | #11 | [46243633078](https://github.com/yogex/lab/actions/runs/46243633078) | 22408da | failure | calendar.spec.ts:306 phone-webkit, aborted prefetch errors |
| F3 #7 | #11 | [46244414747](https://github.com/yogex/lab/actions/runs/46244414747) | 147beac | success | after CI fix round 1; merged |
| F4 #8 | #13 | [46248355236](https://github.com/yogex/lab/actions/runs/46248355236) | a31648e | success | high tier; left open, not merged |

### Time per step (seconds; gate rows are time spent waiting for the simulated human)

**#5 F1: Todo collection; list, add, complete, delete**, run `1e299a9e-b763-4115-9414-f9c4e0385dbd` (bengine-build)

| Step | Runs | Seconds | Cost (USD) | Last state |
|---|---|---|---|---|
| specify | 1 | 50 | 0.29 | completed |
| clarify-ask | 1 | 20 | 0.25 | completed |
| clarify-answer | 2 | 37 | 0.00 | completed |
| clarify-apply | 1 | 25 | 0.16 | completed |
| plan | 1 | 97 | 0.46 | completed |
| tasks | 1 | 102 | 0.56 | completed |
| spec-commit | 1 | 0 | 0.00 | completed |
| spec-approval | 2 | 39 | 0.00 | completed |
| spec-rejected | 0 | 0 | 0.00 | skipped |
| implement | 1 | 657 | 1.75 | completed |
| checks | 1 | 0 | 0.00 | failed |
| fix | 0 | 0 | 0.00 | skipped |
| checks-final | 0 | 0 | 0.00 | skipped |
| blocked | 0 | 0 | 0.00 | skipped |
| review-pack | 0 | 0 | 0.00 | skipped |
| review | 0 | 0 | 0.00 | skipped |
| address | 0 | 0 | 0.00 | skipped |
| recheck | 0 | 0 | 0.00 | skipped |
| review-2 | 0 | 0 | 0.00 | skipped |
| verdict | 1 | 0 | 0.00 | completed |
| push | 0 | 0 | 0.00 | skipped |

**#5 F1: Todo collection; list, add, complete, delete**, run `b63f4cf5-7337-4eff-a92c-1d38cc10b8a0` (bengine-ship)

| Step | Runs | Seconds | Cost (USD) | Last state |
|---|---|---|---|---|
| checks | 1 | 23 | 0.00 | completed |
| fix | 0 | 0 | 0.00 | skipped |
| checks-final | 1 | 0 | 0.00 | completed |
| blocked | 0 | 0 | 0.00 | skipped |
| review-pack | 1 | 0 | 0.00 | completed |
| review | 1 | 53 | 0.69 | completed |
| address | 1 | 101 | 0.38 | completed |
| recheck | 1 | 24 | 0.00 | completed |
| review-2 | 1 | 42 | 0.60 | completed |
| verdict | 3 | 0 | 0.00 | completed |
| review-failed | 0 | 0 | 0.00 | skipped |
| push | 1 | 2 | 0.00 | completed |
| pr | 2 | 423 | 0.00 | completed |
| merge | 2 | 11 | 0.00 | completed |

**#6 F2: Due dates and a month calendar view**, run `2c1c1235-05e6-464f-864d-fbd30bd6e957` (bengine-build)

| Step | Runs | Seconds | Cost (USD) | Last state |
|---|---|---|---|---|
| specify | 1 | 74 | 0.41 | completed |
| clarify-ask | 1 | 17 | 0.11 | completed |
| clarify-answer | 2 | 36 | 0.00 | completed |
| clarify-apply | 1 | 22 | 0.15 | completed |
| plan | 1 | 160 | 0.75 | completed |
| tasks | 1 | 118 | 0.71 | completed |
| spec-commit | 1 | 0 | 0.00 | completed |
| spec-approval | 2 | 28 | 0.00 | completed |
| spec-rejected | 0 | 0 | 0.00 | skipped |
| implement | 1 | 1043 | 2.49 | completed |
| checks | 1 | 42 | 0.00 | completed |
| fix | 0 | 0 | 0.00 | skipped |
| checks-final | 1 | 0 | 0.00 | completed |
| blocked | 0 | 0 | 0.00 | skipped |
| review-pack | 1 | 1 | 0.00 | completed |
| review | 1 | 39 | 0.55 | completed |
| address | 0 | 0 | 0.00 | skipped |
| recheck | 0 | 0 | 0.00 | skipped |
| review-2 | 0 | 0 | 0.00 | skipped |
| verdict | 1 | 0 | 0.00 | completed |
| push | 0 | 0 | 0.00 | skipped |

**#6 F2: Due dates and a month calendar view**, run `47c9c76c-d039-4919-a515-c0422134b6e6` (bengine-ship)

| Step | Runs | Seconds | Cost (USD) | Last state |
|---|---|---|---|---|
| checks | 1 | 41 | 0.00 | completed |
| fix | 0 | 0 | 0.00 | skipped |
| checks-final | 1 | 0 | 0.00 | completed |
| blocked | 0 | 0 | 0.00 | skipped |
| review-pack | 1 | 0 | 0.00 | completed |
| review | 1 | 44 | 0.56 | completed |
| address | 0 | 0 | 0.00 | skipped |
| recheck | 0 | 0 | 0.00 | skipped |
| review-2 | 0 | 0 | 0.00 | skipped |
| verdict | 3 | 0 | 0.00 | completed |
| review-failed | 0 | 0 | 0.00 | skipped |
| push | 1 | 2 | 0.00 | completed |
| pr | 2 | 645 | 0.00 | completed |
| merge | 2 | 4 | 0.00 | completed |

**#7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes**, run `c14a9d76-5224-4598-902f-7888144b29af` (bengine-build)

| Step | Runs | Seconds | Cost (USD) | Last state |
|---|---|---|---|---|
| specify | 1 | 69 | 0.41 | completed |
| clarify-ask | 1 | 19 | 0.13 | completed |
| clarify-answer | 2 | 19 | 0.00 | completed |
| clarify-apply | 1 | 38 | 0.21 | completed |
| plan | 1 | 262 | 1.15 | completed |
| tasks | 2 | 147 | 1.15 | completed |
| spec-commit | 1 | 0 | 0.00 | completed |
| spec-approval | 2 | 16 | 0.00 | completed |
| spec-rejected | 0 | 0 | 0.00 | skipped |
| implement | 1 | 747 | 1.93 | completed |
| checks | 1 | 78 | 0.00 | completed |
| fix | 0 | 0 | 0.00 | skipped |
| checks-final | 1 | 0 | 0.00 | completed |
| blocked | 0 | 0 | 0.00 | skipped |
| review-pack | 1 | 1 | 0.00 | completed |
| review | 1 | 50 | 0.71 | completed |
| address | 0 | 0 | 0.00 | skipped |
| recheck | 0 | 0 | 0.00 | skipped |
| review-2 | 0 | 0 | 0.00 | skipped |
| verdict | 3 | 0 | 0.00 | completed |
| push | 1 | 2 | 0.00 | completed |
| review-failed | 0 | 0 | 0.00 | skipped |
| pr | 2 | 1656 | 0.00 | completed |
| merge | 2 | 6 | 0.00 | completed |

**#7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes**, run `e70cc8cf-af35-48ba-9853-bc0331458c69` (bengine-cifix)

| Step | Runs | Seconds | Cost (USD) | Last state |
|---|---|---|---|---|
| ci-fix | 1 | 246 | 0.35 | completed |
| checks | 1 | 72 | 0.00 | completed |
| blocked | 0 | 0 | 0.00 | skipped |
| push | 1 | 2 | 0.00 | completed |
| pr | 2 | 499 | 0.00 | completed |

**#7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes**, run `223590aa-f532-4bd2-b7bd-2540def8c206` (bengine-ship)

| Step | Runs | Seconds | Cost (USD) | Last state |
|---|---|---|---|---|
| checks | 1 | 79 | 0.00 | completed |
| fix | 0 | 0 | 0.00 | skipped |
| checks-final | 1 | 0 | 0.00 | completed |
| blocked | 0 | 0 | 0.00 | skipped |
| review-pack | 1 | 1 | 0.00 | completed |
| review | 1 | 37 | 0.58 | completed |
| address | 0 | 0 | 0.00 | skipped |
| recheck | 0 | 0 | 0.00 | skipped |
| review-2 | 0 | 0 | 0.00 | skipped |
| verdict | 3 | 0 | 0.00 | completed |
| review-failed | 0 | 0 | 0.00 | skipped |
| push | 1 | 0 | 0.00 | completed |
| pr | 2 | 59 | 0.00 | completed |
| merge | 2 | 5 | 0.00 | completed |

**#8 F4: Sign-in with Payload users; each user sees only their own todos**, run `c5ed186e-7d3c-4527-bb9c-1e0d098009d3` (bengine-build)

| Step | Runs | Seconds | Cost (USD) | Last state |
|---|---|---|---|---|
| specify | 1 | 93 | 0.46 | completed |
| clarify-ask | 1 | 42 | 0.32 | completed |
| clarify-answer | 2 | 36 | 0.00 | completed |
| clarify-apply | 1 | 30 | 0.18 | completed |
| plan | 1 | 278 | 1.18 | completed |
| tasks | 1 | 184 | 0.95 | completed |
| spec-commit | 1 | 0 | 0.00 | completed |
| spec-approval | 2 | 36 | 0.00 | completed |
| spec-rejected | 0 | 0 | 0.00 | skipped |
| implement | 1 | 1544 | 3.86 | completed |
| checks | 1 | 163 | 0.00 | completed |
| fix | 0 | 0 | 0.00 | skipped |
| checks-final | 1 | 0 | 0.00 | completed |
| blocked | 0 | 0 | 0.00 | skipped |
| review-pack | 1 | 1 | 0.00 | completed |
| review | 1 | 73 | 0.83 | completed |
| address | 0 | 0 | 0.00 | skipped |
| recheck | 0 | 0 | 0.00 | skipped |
| review-2 | 0 | 0 | 0.00 | skipped |
| verdict | 3 | 0 | 0.00 | completed |
| review-failed | 0 | 0 | 0.00 | skipped |
| push | 1 | 2 | 0.00 | completed |
| pr | 2 | 857 | 0.00 | completed |
| merge | 2 | 6 | 0.00 | completed |

