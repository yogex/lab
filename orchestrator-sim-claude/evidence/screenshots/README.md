# Screenshots

Taken 2026-11-29 about 14:18 UTC, after the overnight run, by `scripts/screenshots/capture.cjs` (Playwright Chromium). They show the built app at two commits. They were not captured during the run.

| Set | App commit | What it is |
|---|---|---|
| `f1-*`, `f2-*`, `f3-*` | 7524a52 (todo-cal identical to merged `simulation/claude` @ 2499bf1; `git diff` of `todo-cal/` is empty) | F1 to F3, no sign-in |
| `f4-*` | a31648e | F4, the head of open PR #13 |

Data is seeded sample data and throwaway users (`shots-*@example.test`, random passwords never stored). The database is a throwaway SQLite file created for each capture. Chromium only: there are no WebKit or Safari screenshots. Phone shots use Playwright's Pixel 7 profile; desktop shots are 1200x800.

`manifest-base.json` and `manifest-f4.json` list each file with its size and sha256. `f4-api-check.json` holds the REST results for the F4 access checks.

To re-take them (the app must be built, and needs `pnpm`, Node 22 and Playwright Chromium):

    node scripts/screenshots/capture.cjs base <worktree>/todo-cal evidence/screenshots
    node scripts/screenshots/capture.cjs f4   <worktree>/todo-cal evidence/screenshots
