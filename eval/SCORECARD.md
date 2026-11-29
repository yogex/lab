# Eval scorecard

Generated 2026-11-29T09:47:14.998Z by `.archon/workflows/bengine/eval.yaml` (Archon run `c804d46c-c6b4-45bc-bd8e-1ecbdfe1324b`).
Source: Archon run history `/root/.archon/archon.db` (workflow `bengine-build,bengine-ship`), run artifacts, Playwright JSON report, Lighthouse JSON. All numbers are measured; none are estimates.

## Playwright journeys (against a local production build of `simulation/claude`)

Totals: expected 160, unexpected (failed) 0, flaky 0, skipped 0; duration 57.1s.

| Project | Test | Status | Seconds |
|---|---|---|---|
| desktop | calendar.spec.ts › AC3: /calendar with no month shows the current month heading "November 2026" and h1 "Calendar" | passed | 0.6 |
| desktop | calendar.spec.ts › AC3: column headers are Mon, Tue, Wed, Thu, Fri, Sat, Sun in order | passed | 0.3 |
| desktop | calendar.spec.ts › AC3: the grid for November 2026 has 6 week rows and its first cell is 2026-10-26 marked data-outside | passed | 0.3 |
| desktop | calendar.spec.ts › AC3: a todo due 2026-11-14 appears in td[data-date="2026-11-14"] and in no other cell | passed | 0.3 |
| desktop | calendar.spec.ts › AC3: a todo without a due date does not appear anywhere on the calendar | passed | 0.3 |
| desktop | calendar.spec.ts › AC3: two todos due on the same day both appear in that cell | passed | 0.3 |
| desktop | calendar.spec.ts › AC3: a todo due on an adjacent-month day (2026-10-31) is not shown in the November grid's outside cell | passed | 0.4 |
| desktop | calendar.spec.ts › AC3: a long title wraps inside its cell with no horizontal scroll and is fully visible | passed | 0.5 |
| desktop | calendar.spec.ts › AC3: the calendar has a "Todos" link to / and the home page "Calendar" link reaches /calendar | passed | 0.4 |
| desktop | calendar.spec.ts › AC3: titles with markup are shown as plain text | passed | 0.2 |
| desktop | calendar.spec.ts › AC5: today's cell 2026-11-14 has aria-current="date" and no other cell does | passed | 0.2 |
| desktop | calendar.spec.ts › AC5: a completed todo's title is struck through (text-decoration-line line-through, data-completed) and a not-completed one is not | passed | 0.3 |
| phone | calendar.spec.ts › AC3: /calendar with no month shows the current month heading "November 2026" and h1 "Calendar" | passed | 0.3 |
| phone | calendar.spec.ts › AC3: column headers are Mon, Tue, Wed, Thu, Fri, Sat, Sun in order | passed | 0.2 |
| phone | calendar.spec.ts › AC3: the grid for November 2026 has 6 week rows and its first cell is 2026-10-26 marked data-outside | passed | 0.2 |
| phone | calendar.spec.ts › AC3: a todo due 2026-11-14 appears in td[data-date="2026-11-14"] and in no other cell | passed | 0.2 |
| phone | calendar.spec.ts › AC3: a todo without a due date does not appear anywhere on the calendar | passed | 0.2 |
| phone | calendar.spec.ts › AC3: two todos due on the same day both appear in that cell | passed | 0.2 |
| phone | calendar.spec.ts › AC3: a todo due on an adjacent-month day (2026-10-31) is not shown in the November grid's outside cell | passed | 0.3 |
| phone | calendar.spec.ts › AC3: a long title wraps inside its cell with no horizontal scroll and is fully visible | passed | 0.5 |
| phone | calendar.spec.ts › AC3: the calendar has a "Todos" link to / and the home page "Calendar" link reaches /calendar | passed | 0.4 |
| phone | calendar.spec.ts › AC3: titles with markup are shown as plain text | passed | 0.2 |
| phone | calendar.spec.ts › AC5: today's cell 2026-11-14 has aria-current="date" and no other cell does | passed | 0.2 |
| phone | calendar.spec.ts › AC5: a completed todo's title is struck through (text-decoration-line line-through, data-completed) and a not-completed one is not | passed | 0.3 |
| desktop | calendar.spec.ts › AC3: a todo due 2026-11-14 stays in that cell in America/Los_Angeles and Pacific/Kiritimati (America/Los_Angeles) | passed | 0.3 |
| phone | calendar.spec.ts › AC3: a todo due 2026-11-14 stays in that cell in America/Los_Angeles and Pacific/Kiritimati (America/Los_Angeles) | passed | 0.4 |
| desktop | calendar.spec.ts › AC3: a todo due 2026-11-14 stays in that cell in America/Los_Angeles and Pacific/Kiritimati (Pacific/Kiritimati) | passed | 0.3 |
| phone | calendar.spec.ts › AC3: a todo due 2026-11-14 stays in that cell in America/Los_Angeles and Pacific/Kiritimati (Pacific/Kiritimati) | passed | 0.3 |
| desktop | calendar.spec.ts › AC5: today follows the browser's local zone (already 2026-11-15 in UTC+14) | passed | 0.2 |
| phone | calendar.spec.ts › AC5: today follows the browser's local zone (already 2026-11-15 in UTC+14) | passed | 0.2 |
| desktop | calendar.spec.ts › AC4: Next from ?month=2026-11 shows "December 2026" and URL /calendar?month=2026-12 | passed | 0.3 |
| desktop | calendar.spec.ts › AC4: Next from ?month=2026-12 shows "January 2027" and URL ?month=2027-01 | passed | 0.3 |
| desktop | calendar.spec.ts › AC4: Previous from ?month=2027-01 shows "December 2026" and URL ?month=2026-12 | passed | 0.3 |
| desktop | calendar.spec.ts › AC4: Next from /calendar (no param) goes to ?month=2026-12 | passed | 0.3 |
| desktop | calendar.spec.ts › AC4: opening /calendar?month=2026-12 directly shows a todo due 2026-12-25 in the 25th's cell, and it survives a reload | passed | 0.3 |
| desktop | calendar.spec.ts › AC4: invalid month params (2026-13, abc, empty, 2026-1) show the current month "November 2026" with status 200 and no error | passed | 0.6 |
| desktop | calendar.spec.ts › AC4: Previous and Next links are at least 44×44px and have exact hrefs | passed | 0.3 |
| desktop | calendar.spec.ts › AC5: no cell is marked today when the shown month is not the current month (?month=2026-12) | passed | 0.3 |
| phone | calendar.spec.ts › AC4: Next from ?month=2026-11 shows "December 2026" and URL /calendar?month=2026-12 | passed | 0.3 |
| phone | calendar.spec.ts › AC4: Next from ?month=2026-12 shows "January 2027" and URL ?month=2027-01 | passed | 0.3 |
| phone | calendar.spec.ts › AC4: Previous from ?month=2027-01 shows "December 2026" and URL ?month=2026-12 | passed | 0.3 |
| phone | calendar.spec.ts › AC4: Next from /calendar (no param) goes to ?month=2026-12 | passed | 0.3 |
| phone | calendar.spec.ts › AC4: opening /calendar?month=2026-12 directly shows a todo due 2026-12-25 in the 25th's cell, and it survives a reload | passed | 0.3 |
| phone | calendar.spec.ts › AC4: invalid month params (2026-13, abc, empty, 2026-1) show the current month "November 2026" with status 200 and no error | passed | 0.6 |
| phone | calendar.spec.ts › AC4: Previous and Next links are at least 44×44px and have exact hrefs | passed | 0.3 |
| phone | calendar.spec.ts › AC5: no cell is marked today when the shown month is not the current month (?month=2026-12) | passed | 0.3 |
| desktop | journey.spec.ts › AC4a: add a todo with a due date and see it in the list and on the calendar | passed | 0.5 |
| desktop | journey.spec.ts › AC4b: complete it and see it struck through in the list and on the calendar | passed | 0.6 |
| desktop | journey.spec.ts › AC4c: delete it and see it gone from the list and the calendar | passed | 0.5 |
| phone | journey.spec.ts › AC4a: add a todo with a due date and see it in the list and on the calendar | passed | 0.5 |
| phone | journey.spec.ts › AC4b: complete it and see it struck through in the list and on the calendar | passed | 0.6 |
| phone | journey.spec.ts › AC4c: delete it and see it gone from the list and the calendar | passed | 0.7 |
| desktop | layout.spec.ts › AC1: every page shows one shared header with Todos and Calendar links | passed | 0.4 |
| desktop | layout.spec.ts › AC1: the current page link is marked aria-current="page" | passed | 0.5 |
| desktop | layout.spec.ts › AC1: header links move between the list and the calendar | passed | 0.3 |
| desktop | layout.spec.ts › AC1: at 375px the header fits with both links visible and each link at least 44×44 | passed | 0.5 |
| phone | layout.spec.ts › AC1: every page shows one shared header with Todos and Calendar links | passed | 0.5 |
| phone | layout.spec.ts › AC1: the current page link is marked aria-current="page" | passed | 0.5 |
| phone | layout.spec.ts › AC1: header links move between the list and the calendar | passed | 0.4 |
| phone | layout.spec.ts › AC1: at 375px the header fits with both links visible and each link at least 44×44 | passed | 0.6 |
| desktop | layout.spec.ts › AC2: at 375px the list does not scroll horizontally with a 200-character unbroken title | passed | 0.2 |
| desktop | layout.spec.ts › AC2: at 375px the calendar fits seven columns and shows a count instead of titles | passed | 0.4 |
| desktop | layout.spec.ts › AC2: tapping a day shows that day's todos in a panel and puts the day in the URL | passed | 0.4 |
| desktop | layout.spec.ts › AC2: tapping an empty day shows the empty message | passed | 0.3 |
| desktop | layout.spec.ts › AC2: outside-month cells have no day link | passed | 0.2 |
| desktop | layout.spec.ts › AC2: Previous/Next links omit day= and clear the selection | passed | 0.3 |
| desktop | layout.spec.ts › AC2: an invalid or other-month day= shows no panel and no error | passed | 0.4 |
| desktop | layout.spec.ts › AC2: a day link has an accessible name with the date and todo count | passed | 0.2 |
| desktop | layout.spec.ts › AC2: at desktop width cells still show titles and clicking a day opens the panel | passed | 0.4 |
| phone | layout.spec.ts › AC2: at 375px the list does not scroll horizontally with a 200-character unbroken title | passed | 0.2 |
| phone | layout.spec.ts › AC2: at 375px the calendar fits seven columns and shows a count instead of titles | passed | 0.4 |
| phone | layout.spec.ts › AC2: tapping a day shows that day's todos in a panel and puts the day in the URL | passed | 0.4 |
| phone | layout.spec.ts › AC2: tapping an empty day shows the empty message | passed | 0.4 |
| phone | layout.spec.ts › AC2: outside-month cells have no day link | passed | 0.2 |
| phone | layout.spec.ts › AC2: Previous/Next links omit day= and clear the selection | passed | 0.3 |
| phone | layout.spec.ts › AC2: an invalid or other-month day= shows no panel and no error | passed | 0.4 |
| phone | layout.spec.ts › AC2: a day link has an accessible name with the date and todo count | passed | 0.3 |
| phone | layout.spec.ts › AC2: at desktop width cells still show titles and clicking a day opens the panel | passed | 0.4 |
| desktop | layout.spec.ts › AC3: at phone size every control is at least 44×44 | passed | 0.8 |
| desktop | layout.spec.ts › AC5: at 375px / and /calendar have no horizontal overflow and controls are at least 44px | passed | 0.8 |
| phone | layout.spec.ts › AC3: at phone size every control is at least 44×44 | passed | 0.8 |
| phone | layout.spec.ts › AC5: at 375px / and /calendar have no horizontal overflow and controls are at least 44px | passed | 0.7 |
| desktop | smoke.spec.ts › home page renders | passed | 0.2 |
| phone | smoke.spec.ts › home page renders | passed | 0.2 |
| desktop | todos.spec.ts › AC2: shows the empty-state message when there are no todos | passed | 0.2 |
| desktop | todos.spec.ts › AC2: lists todos newest first | passed | 0.2 |
| desktop | todos.spec.ts › AC1: server rejects an empty or whitespace-only title | passed | 0.1 |
| desktop | todos.spec.ts › AC1: server rejects a 201-character title | passed | 0.0 |
| desktop | todos.spec.ts › AC1: server accepts a 200-character title | passed | 0.0 |
| desktop | todos.spec.ts › AC1: server trims the title and defaults completed to false | passed | 0.0 |
| phone | todos.spec.ts › AC2: shows the empty-state message when there are no todos | passed | 0.2 |
| phone | todos.spec.ts › AC2: lists todos newest first | passed | 0.2 |
| phone | todos.spec.ts › AC1: server rejects an empty or whitespace-only title | passed | 0.0 |
| phone | todos.spec.ts › AC1: server rejects a 201-character title | passed | 0.0 |
| phone | todos.spec.ts › AC1: server accepts a 200-character title | passed | 0.0 |
| phone | todos.spec.ts › AC1: server trims the title and defaults completed to false | passed | 0.0 |
| desktop | todos.spec.ts › AC3: adds a todo by pressing Enter without a full page reload | passed | 0.4 |
| desktop | todos.spec.ts › AC3: adds a todo with the Add button without a full page reload | passed | 0.4 |
| desktop | todos.spec.ts › AC3: rejects an empty title with a visible message | passed | 0.3 |
| desktop | todos.spec.ts › AC3: rejects a title over 200 characters with a visible message | passed | 0.2 |
| desktop | todos.spec.ts › AC3: validation message clears after a valid submit | passed | 0.3 |
| desktop | todos.spec.ts › AC3: rapid repeated Enter creates only one todo | passed | 0.3 |
| desktop | todos.spec.ts › AC3: shows an error and leaves the list unchanged when the server fails | passed | 0.3 |
| phone | todos.spec.ts › AC3: adds a todo by pressing Enter without a full page reload | passed | 0.3 |
| phone | todos.spec.ts › AC3: adds a todo with the Add button without a full page reload | passed | 0.4 |
| phone | todos.spec.ts › AC3: rejects an empty title with a visible message | passed | 0.3 |
| phone | todos.spec.ts › AC3: rejects a title over 200 characters with a visible message | passed | 0.2 |
| phone | todos.spec.ts › AC3: validation message clears after a valid submit | passed | 0.2 |
| phone | todos.spec.ts › AC3: rapid repeated Enter creates only one todo | passed | 0.3 |
| phone | todos.spec.ts › AC3: shows an error and leaves the list unchanged when the server fails | passed | 0.2 |
| desktop | todos.spec.ts › AC4: ticking the checkbox marks the todo complete and strikes it through | passed | 0.3 |
| desktop | todos.spec.ts › AC4: completed state survives a page reload | passed | 0.3 |
| desktop | todos.spec.ts › AC4: unticking returns it to not complete and that survives a reload | passed | 0.5 |
| desktop | todos.spec.ts › AC4: completing a todo does not change its position | passed | 0.3 |
| desktop | todos.spec.ts › AC4: a failed toggle shows an error and leaves the checkbox unchanged | passed | 0.3 |
| phone | todos.spec.ts › AC4: ticking the checkbox marks the todo complete and strikes it through | passed | 0.3 |
| phone | todos.spec.ts › AC4: completed state survives a page reload | passed | 0.4 |
| phone | todos.spec.ts › AC4: unticking returns it to not complete and that survives a reload | passed | 0.5 |
| phone | todos.spec.ts › AC4: completing a todo does not change its position | passed | 0.3 |
| phone | todos.spec.ts › AC4: a failed toggle shows an error and leaves the checkbox unchanged | passed | 0.3 |
| desktop | todos.spec.ts › AC5: deleting a todo removes it from the list and others remain | passed | 0.4 |
| desktop | todos.spec.ts › AC5: a deleted todo stays gone after reload | passed | 0.4 |
| desktop | todos.spec.ts › AC5: deleting the last todo shows the empty-state message | passed | 0.4 |
| desktop | todos.spec.ts › AC5: a failed delete shows an error and keeps the todo | passed | 0.3 |
| phone | todos.spec.ts › AC5: deleting a todo removes it from the list and others remain | passed | 0.3 |
| phone | todos.spec.ts › AC5: a deleted todo stays gone after reload | passed | 0.4 |
| phone | todos.spec.ts › AC5: deleting the last todo shows the empty-state message | passed | 0.3 |
| phone | todos.spec.ts › AC5: a failed delete shows an error and keeps the todo | passed | 0.3 |
| desktop | todos.spec.ts › AC2: no horizontal scroll and 44px touch targets with a long title | passed | 0.3 |
| desktop | todos.spec.ts › AC3: markup in a title is shown as plain text | passed | 0.4 |
| phone | todos.spec.ts › AC2: no horizontal scroll and 44px touch targets with a long title | passed | 0.3 |
| phone | todos.spec.ts › AC3: markup in a title is shown as plain text | passed | 0.3 |
| desktop | todos.spec.ts › AC1: POST without dueDate, with null and with "" saves dueDate null (201) | passed | 0.1 |
| desktop | todos.spec.ts › AC1: POST with dueDate 2026-12-01 returns exactly "2026-12-01" | passed | 0.0 |
| desktop | todos.spec.ts › AC1: POST rejects 2026-02-30, 2026-13-01, 12/01/2026, a full timestamp and 42 with 400 and the dueDate message, and creates nothing | passed | 0.1 |
| desktop | todos.spec.ts › AC1: PATCH { completed } leaves dueDate unchanged | passed | 0.0 |
| desktop | todos.spec.ts › AC1: a todo without a due date can still be completed, un-completed and deleted via the UI | passed | 0.4 |
| phone | todos.spec.ts › AC1: POST without dueDate, with null and with "" saves dueDate null (201) | passed | 0.0 |
| phone | todos.spec.ts › AC1: POST with dueDate 2026-12-01 returns exactly "2026-12-01" | passed | 0.0 |
| phone | todos.spec.ts › AC1: POST rejects 2026-02-30, 2026-13-01, 12/01/2026, a full timestamp and 42 with 400 and the dueDate message, and creates nothing | passed | 0.0 |
| phone | todos.spec.ts › AC1: PATCH { completed } leaves dueDate unchanged | passed | 0.0 |
| phone | todos.spec.ts › AC1: a todo without a due date can still be completed, un-completed and deleted via the UI | passed | 0.4 |
| desktop | todos.spec.ts › AC2: adding "Pay rent" with due date 2026-12-01 shows 2026-12-01 next to its title in time[datetime="2026-12-01"] | passed | 0.3 |
| desktop | todos.spec.ts › AC2: adding "Read book" with no due date shows no time element | passed | 0.3 |
| desktop | todos.spec.ts › AC2: title and due-date inputs are both cleared after a successful add and the title input is refocused | passed | 0.3 |
| desktop | todos.spec.ts › AC2: due date survives a reload without shifting a day | passed | 0.3 |
| desktop | todos.spec.ts › AC2: due-date input is at least 44px tall and the home page has no horizontal scroll at the project's width with a dated long title | passed | 0.3 |
| desktop | todos.spec.ts › AC2: the home page has a "Calendar" link to /calendar | passed | 0.2 |
| desktop | todos.spec.ts › AC1: an invalid due date from the server is shown in the alert | passed | 0.3 |
| phone | todos.spec.ts › AC2: adding "Pay rent" with due date 2026-12-01 shows 2026-12-01 next to its title in time[datetime="2026-12-01"] | passed | 0.3 |
| phone | todos.spec.ts › AC2: adding "Read book" with no due date shows no time element | passed | 0.2 |
| phone | todos.spec.ts › AC2: title and due-date inputs are both cleared after a successful add and the title input is refocused | passed | 0.3 |
| phone | todos.spec.ts › AC2: due date survives a reload without shifting a day | passed | 0.3 |
| phone | todos.spec.ts › AC2: due-date input is at least 44px tall and the home page has no horizontal scroll at the project's width with a dated long title | passed | 0.2 |
| phone | todos.spec.ts › AC2: the home page has a "Calendar" link to /calendar | passed | 0.2 |
| phone | todos.spec.ts › AC1: an invalid due date from the server is shown in the alert | passed | 0.3 |
| desktop | todos.spec.ts › AC2: due date does not shift in America/Los_Angeles and Pacific/Kiritimati (America/Los_Angeles) | passed | 0.4 |
| phone | todos.spec.ts › AC2: due date does not shift in America/Los_Angeles and Pacific/Kiritimati (America/Los_Angeles) | passed | 0.3 |
| desktop | todos.spec.ts › AC2: due date does not shift in America/Los_Angeles and Pacific/Kiritimati (Pacific/Kiritimati) | passed | 0.4 |
| phone | todos.spec.ts › AC2: due date does not shift in America/Los_Angeles and Pacific/Kiritimati (Pacific/Kiritimati) | passed | 0.3 |

## Lighthouse

| Page | Form factor | Performance | Accessibility | Best practices |
|---|---|---|---|---|
| http://localhost:3300/ | desktop | 100 | 100 | 96 |
| http://localhost:3300/ | mobile | 96 | 100 | 96 |
| http://localhost:3300/calendar | desktop | 100 | 95 | 96 |
| http://localhost:3300/calendar | mobile | 96 | 95 | 96 |

## Build engine, per feature (from Archon run history)

One row per Archon run. A feature can need several runs: a harness failure, or `bengine-ship` re-running only the checks/review/PR tail.

| Feature | Run | Workflow | Status | Steps run | Implement iterations | Fix rounds | Review rounds | Failed checks (all rounds) | Wall time (min) | Agent cost (USD) |
|---|---|---|---|---|---|---|---|---|---|---|
| #5 F1: Todo collection; list, add, complete, delete | `eb22e1c0` | bengine-build | failed | 0 | 0 | 0 | 0 | none | 0.1 | 0.00 |
| #5 F1: Todo collection; list, add, complete, delete | `70d1be12` | bengine-build | failed | 0 | 0 | 0 | 0 | none | 0.1 | 0.00 |
| #5 F1: Todo collection; list, add, complete, delete | `1e299a9e` | bengine-build | cancelled | 11 | 1 | 0 | 0 | none | 16.6 | 3.46 |
| #5 F1: Todo collection; list, add, complete, delete | `b63f4cf5` | bengine-ship | completed | 11 | 0 | 0 | 2 | none | 7.8 | 1.67 |
| #6 F2: Due dates and a month calendar view | `2c1c1235` | bengine-build | cancelled | 14 | 1 | 0 | 0 | none | 26.0 | 5.18 |
| #6 F2: Due dates and a month calendar view | `47c9c76c` | bengine-ship | completed | 8 | 0 | 0 | 1 | none | 7.0 | 0.56 |
| #7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes | `c14a9d76` | bengine-build | completed | 17 | 1 | 0 | 0 | none | 250.5 | 5.70 |
| #7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes | `223590aa` | bengine-ship | completed | 8 | 0 | 0 | 1 | none | 2.6 | 0.58 |
| #8 F4: Sign-in with Payload users; each user sees only their own todos | `c5ed186e` | bengine-build | completed | 17 | 1 | 0 | 0 | none | 48.2 | 7.79 |

### Totals per feature

| Feature | Runs | Steps run | Fix rounds | Failed check runs | Agent cost (USD) |
|---|---|---|---|---|---|
| #5 F1: Todo collection; list, add, complete, delete | 4 | 22 | 0 | 0 | 5.13 |
| #6 F2: Due dates and a month calendar view | 2 | 22 | 0 | 0 | 5.74 |
| #7 F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes | 2 | 25 | 0 | 0 | 6.28 |
| #8 F4: Sign-in with Payload users; each user sees only their own todos | 1 | 17 | 0 | 0 | 7.79 |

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
| ship__checks | 1 | 42 | 0.00 | completed |
| ship__fix | 0 | 0 | 0.00 | skipped |
| ship__checks-final | 1 | 0 | 0.00 | completed |
| ship__blocked | 0 | 0 | 0.00 | skipped |
| ship__review-pack | 1 | 1 | 0.00 | completed |
| ship__review | 1 | 39 | 0.55 | completed |
| ship__address | 0 | 0 | 0.00 | skipped |
| ship__recheck | 0 | 0 | 0.00 | skipped |
| ship__review-2 | 0 | 0 | 0.00 | skipped |
| ship__verdict | 1 | 0 | 0.00 | completed |
| ship__push | 0 | 0 | 0.00 | skipped |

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
| ship__checks | 1 | 78 | 0.00 | completed |
| ship__fix | 0 | 0 | 0.00 | skipped |
| ship__checks-final | 1 | 0 | 0.00 | completed |
| ship__blocked | 0 | 0 | 0.00 | skipped |
| ship__review-pack | 1 | 1 | 0.00 | completed |
| ship__review | 1 | 50 | 0.71 | completed |
| ship__address | 0 | 0 | 0.00 | skipped |
| ship__recheck | 0 | 0 | 0.00 | skipped |
| ship__review-2 | 0 | 0 | 0.00 | skipped |
| ship__verdict | 3 | 0 | 0.00 | completed |
| ship__push | 1 | 2 | 0.00 | completed |
| ship__review-failed | 0 | 0 | 0.00 | skipped |
| ship__pr | 2 | 1656 | 0.00 | completed |
| ship__merge | 2 | 6 | 0.00 | completed |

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
| ship__checks | 1 | 163 | 0.00 | completed |
| ship__fix | 0 | 0 | 0.00 | skipped |
| ship__checks-final | 1 | 0 | 0.00 | completed |
| ship__blocked | 0 | 0 | 0.00 | skipped |
| ship__review-pack | 1 | 1 | 0.00 | completed |
| ship__review | 1 | 73 | 0.83 | completed |
| ship__address | 0 | 0 | 0.00 | skipped |
| ship__recheck | 0 | 0 | 0.00 | skipped |
| ship__review-2 | 0 | 0 | 0.00 | skipped |
| ship__verdict | 3 | 0 | 0.00 | completed |
| ship__review-failed | 0 | 0 | 0.00 | skipped |
| ship__push | 1 | 2 | 0.00 | completed |
| ship__pr | 2 | 857 | 0.00 | completed |
| ship__merge | 2 | 6 | 0.00 | completed |

