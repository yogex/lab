---

description: "Task list for 002-due-dates-calendar (GitHub issue #6)"
---

# Tasks: Due dates and a month calendar view

**Input**: Design documents from `specs/002-due-dates-calendar/` (spec.md, plan.md, research.md, data-model.md, contracts/, quickstart.md)

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/todos-rest-api.md, contracts/home-page-ui.md, contracts/calendar-page-ui.md

**Tests**: REQUIRED. AC6 and Constitution II ask for them. Every AC has at least one automated test, and its title starts with `ACn:`. These are F2's AC numbers (issue #6). New tests go in `test.describe('F2 …')` blocks so they are not mixed up with F1's `ACn:` tests in the same file. `playwright.config.ts` runs every spec in `todo-cal/tests/e2e/` under **both** the `desktop` and `phone` (Pixel 7) projects, plus `phone-webkit` in CI. An e2e task is done only when its tests pass on `desktop` **and** `phone` (`pnpm test:e2e` runs both). Write each test task before the implementation it covers, and check that it FAILS first.

**Organization**: Tasks are grouped by user story. Every task cites the AC(s) it serves. All paths are relative to the repo root. Run commands from `todo-cal/`.

## Format: `[ID] [P?] [Story] Description (ACn)`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: The user story the task belongs to (US1–US3)

## Exact strings (from contracts/; tests rely on them)

Home: input label `Due date (optional)` · `time.todo-due` with `datetime="YYYY-MM-DD"` · link `Calendar` · alert `Due date must be a valid date (YYYY-MM-DD)`
Calendar: h1 `Calendar` · h2 `<Month> <year>` (e.g. `December 2026`) · links `Previous month`, `Next month`, `Todos` · column headers `Mon` `Tue` `Wed` `Thu` `Fri` `Sat` `Sun` · `td[data-date]`, `data-outside`, `aria-current="date"`, `li[data-completed]` · placeholder `Loading calendar…`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Confirm a green baseline before any change.

- [X] T001 Run `pnpm install`, `pnpm typecheck`, `pnpm lint` and `pnpm test:unit` in `todo-cal/` to confirm the F1 baseline is green. Create `todo-cal/.env` from `todo-cal/.env.example` with a random `PAYLOAD_SECRET` if it is missing, and never commit it (AC1–AC6 baseline; Constitution II/IV)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: The due-date rule, the schema change with its migration and types, the pure month-grid module (AC6), and the e2e helper. Every user story depends on these.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

### Tests first (they must FAIL before T004/T005)

- [X] T002 [P] Write unit tests in `todo-cal/tests/unit/dueDate.test.ts` for the rules in data-model.md `Todo.dueDate` ("`dueDate` rules"), covering `normalizeDueDate`, `validateDueDate`, `isRealIsoDate` and `DUE_DATE_MESSAGE`. Name them after the AC, for example: `AC1: null, undefined, '' and whitespace normalise to null (no due date)`, `AC1: a real date 2026-12-01 is accepted`, `AC1: 2028-02-29 (leap year) is accepted`, `AC1: 2026-02-29 and 2026-02-30 are rejected`, `AC1: 2026-13-01, 2026-1-5, 12/01/2026 and a full timestamp are rejected with "Due date must be a valid date (YYYY-MM-DD)"`, `AC1: a non-string (42) is rejected`, `AC1: 2100-02-29 is rejected (century non-leap)` (AC1, AC6; FR-002)
- [X] T003 [P] Write unit tests in `todo-cal/tests/unit/monthGrid.test.ts` for data-model.md "Calendar month" and "Calendar grid" (`YearMonth.year`, `YearMonth.month`, `CalendarDay.date`, `CalendarDay.day`, `CalendarDay.inMonth`) and research.md R3. Required cases, named after the AC: `AC6: November 2026 starts on a Sunday and has 6 leading October days and 6 weeks`, `AC6: February 2027 starts on a Monday and fits in exactly 4 weeks with no adjacent-month days`, `AC6: February 2028 (leap) has 29 in-month days`, `AC6: February 2026 and February 2100 have 28 in-month days`, `AC6: December 2026 trailing days roll over to 2027-01-01…`, `AC6: every week has 7 consecutive days Monday to Sunday with no gaps or repeats`, `AC6: first day is the Monday on or before the 1st and last day is the Sunday on or after the last day`, `AC6: in-month day count equals the days in the month for all 12 months of 2026`, `AC6: grid is the same when process.env.TZ is changed` (or build in a far-west and far-east zone), `AC4: addMonths rolls 2026-12 +1 to 2027-01 and 2027-01 −1 to 2026-12`, `AC4: parseMonth accepts 2026-12 and rejects 2026-13, 2026-00, 2026-1, abc, '', undefined and arrays`, `AC4: formatMonth pads to YYYY-MM`, `AC3: monthLabel gives "December 2026"`, `AC5: todayIso builds YYYY-MM-DD from a Date's local year/month/day` (AC3, AC4, AC5, AC6; FR-011)

### Implementation

- [X] T004 [P] Create the pure module `todo-cal/src/lib/dueDate.ts`, with no Payload/Next imports, exporting `DUE_DATE_MESSAGE`, `normalizeDueDate(value: unknown): string | null`, `isRealIsoDate(value: string): boolean` and `validateDueDate(value: unknown): true | string`. This is the canonical rule for data-model.md `Todo.dueDate`. Never build a local-time `Date` from the string (research.md R1). Make T002 pass (AC1; FR-001, FR-002)
- [X] T005 [P] Create the pure module `todo-cal/src/lib/monthGrid.ts`, with no React/Payload/Next imports, exporting the `YearMonth` and `CalendarDay` types and `parseMonth`, `formatMonth`, `addMonths`, `toIsoDate`, `monthOf`, `monthLabel`, `todayIso(date: Date)` and `buildMonthGrid(ym): CalendarDay[][]`, per data-model.md "Calendar month" (`YearMonth.year`, `YearMonth.month`) and "Calendar grid" (`CalendarDay.date`, `CalendarDay.day`, `CalendarDay.inMonth`, invariants 1–5) and research.md R3. All grid arithmetic uses `Date.UTC` and `getUTC*`. Only `todayIso` reads local `getFullYear/getMonth/getDate`. Make T003 pass (AC3, AC4, AC5, AC6; FR-011)
- [X] T006 Add the `dueDate` field to `todo-cal/src/collections/Todos.ts` per data-model.md `Todo.dueDate`: `type: 'text'`, not required, field `hooks.beforeValidate` returning `normalizeDueDate(value)`, `validate` delegating to `validateDueDate`, and `admin.description: 'YYYY-MM-DD'`. Add it to `admin.defaultColumns`. Leave `access` unchanged (open until F4) (AC1; FR-001, FR-002, FR-015; Constitution V). Depends on T004
- [X] T007 **Migration (schema change)**: point `DATABASE_URL` at a scratch SQLite file with the existing `init` and `todos` migrations applied (`pnpm payload migrate`), then run `pnpm payload migrate:create due_date`. Commit the generated `todo-cal/src/migrations/<timestamp>_due_date.ts`, `<timestamp>_due_date.json` and the updated `todo-cal/src/migrations/index.ts`. Check the generated SQL against data-model.md "Migration" and research.md R9: up adds the nullable `due_date text` column to `todos`, down removes it, and no other table changes. Do not hand-write the migration. Do not commit the scratch DB. Then on a fresh scratch DB, run `pnpm payload migrate` all the way through and confirm a todo inserted before the `due_date` migration reads back as `dueDate: null` (AC1; Constitution III). Depends on T006
- [X] T008 Run `pnpm generate:types` and commit the regenerated `todo-cal/src/payload-types.ts`. `Todo` must have `dueDate?: string | null`, per data-model.md "Generated type". Run `pnpm generate:importmap` and commit `todo-cal/src/app/(payload)/admin/importMap.js` only if it changed. Commit T006–T008 together, so the schema and its migration land in one commit (AC1). Depends on T007
- [X] T009 Extend the e2e helper `todo-cal/tests/e2e/helpers/todos.ts` per contracts/todos-rest-api.md "Test helper change": `createTodo(request, title, extra?: { dueDate?: string | null; completed?: boolean })` posts `{ title, ...extra }` and PATCHes `completed` if Payload ignores it on create. Existing F1 calls `createTodo(request, title)` must keep working unchanged (AC2–AC5 test seeding). Depends on T008 (types)

**Checkpoint**: `pnpm test:unit` is green (T002, T003), `pnpm payload migrate` on a fresh DB creates `todos.due_date`, `pnpm typecheck` passes, and the F1 e2e suite still passes.

---

## Phase 3: User Story 1 - Give a todo a due date (Priority: P1) 🎯 MVP — AC1, AC2

**Goal**: The add form has an optional due-date input. The list shows the date next to the title in `<time datetime>`. Undated and pre-existing todos work as before.

**Independent Test**: Add one todo with due date 2026-12-01 and one without. The list shows `2026-12-01` only for the first, both inputs clear, and after a reload the same date (not shifted) is still shown.

### Tests for User Story 1 (write first, they must FAIL) ⚠️

- [X] T010 [P] [US1] Add API tests to `todo-cal/tests/e2e/todos.spec.ts` in a new `test.describe('F2 US1 due date API')` with `beforeEach(clearTodos)`, per contracts/todos-rest-api.md "Create" and "Update": `AC1: POST without dueDate, with null and with "" saves dueDate null (201)`, `AC1: POST with dueDate 2026-12-01 returns exactly "2026-12-01"`, `AC1: POST rejects 2026-02-30, 2026-13-01, 12/01/2026, a full timestamp and 42 with 400 and the dueDate message, and creates nothing`, `AC1: PATCH { completed } leaves dueDate unchanged`, `AC1: a todo without a due date can still be completed, un-completed and deleted via the UI` (covers scenario US1-4; runs on desktop and phone) (AC1; FR-001, FR-002)
- [X] T011 [P] [US1] Add UI journey tests to `todo-cal/tests/e2e/todos.spec.ts` in a new `test.describe('F2 US1 due date UI')` with `beforeEach(clearTodos)`, per contracts/home-page-ui.md, run on desktop and phone: `AC2: adding "Pay rent" with due date 2026-12-01 shows 2026-12-01 next to its title in time[datetime="2026-12-01"]` (fill `getByLabel('Due date (optional)')`), `AC2: adding "Read book" with no due date shows no time element`, `AC2: title and due-date inputs are both cleared after a successful add and the title input is refocused`, `AC2: due date survives a reload without shifting a day`, `AC2: due date does not shift in America/Los_Angeles and Pacific/Kiritimati` (`test.use({ timezoneId })` in two nested describes; SC-004), `AC2: due-date input is at least 44px tall and the home page has no horizontal scroll at the project's width with a dated long title` (`scrollWidth <= clientWidth`), `AC2: the home page has a "Calendar" link to /calendar` (FR-014) (AC2; FR-003, FR-004, FR-013, FR-014)

### Implementation for User Story 1

- [X] T012 [US1] Update `todo-cal/src/app/(frontend)/TodoList.tsx` per contracts/home-page-ui.md and research.md R7/R8. Add `<input type="date" id="new-todo-due">` with the label `Due date (optional)` inside the `Add todo` form, as controlled state. POST `{ title: normalizeTodoTitle(title), dueDate: dueDate || null }` (the value is data-model.md `Todo.dueDate`). Run `validateDueDate` on the client before sending and show `DUE_DATE_MESSAGE` in the existing alert. Show server 400 `dueDate` messages through the existing `firstFieldMessage` path. On 2xx, clear both inputs and refocus the title. In each list item, render `<time className="todo-due" dateTime={dueDate}>{dueDate}</time>` after the title only when `dueDate` is set, with no `Date` parsing (AC1, AC2; FR-003, FR-004)
- [X] T013 [US1] Update `todo-cal/src/app/(frontend)/page.tsx`: pass `dueDate` through to `TodoList`'s initial todos if the Local API query uses `select`/mapping, and add a nav `<Link href="/calendar">Calendar</Link>` (AC2; FR-004, FR-014)
- [X] T014 [US1] Update `todo-cal/src/app/(frontend)/styles.css` for the home page: the due-date input is `min-height: 44px`, the title and date sit on one row at desktop and may wrap at 375px, the `.todo-due` style is muted, plus nav link styles. No horizontal scroll (AC2; FR-013; Constitution VI)
- [X] T015 [US1] Run `pnpm typecheck`, `pnpm lint` and `pnpm test:e2e`. T010, T011 and every F1 test must pass on `desktop` and `phone` (AC1, AC2)

**Checkpoint**: US1 is fully usable. Todos can carry a due date, and F1 behaviour is unchanged.

---

## Phase 4: User Story 2 - See this month's todos on a calendar (Priority: P1) — AC3, AC5

**Goal**: `/calendar` shows a Monday-first month grid. Each dated todo's title is in its cell, undated todos are absent, today's cell is marked, and completed todos are struck through.

**Independent Test**: With the clock fixed to 2026-11-14 local, seed "Dentist" (2026-11-14), "Gym" (2026-11-14, completed) and "Undated" (no date). Open `/calendar` and check the November 2026 heading, the Mon–Sun headers, both titles in the 14th's cell only, the strike-through, `aria-current="date"` on the 14th only, and that "Undated" is absent.

### Tests for User Story 2 (write first, they must FAIL) ⚠️

- [X] T016 [US2] Create `todo-cal/tests/e2e/calendar.spec.ts` with `test.describe('F2 US2 calendar')`, `beforeEach(clearTodos)` and seeding via `createTodo(request, title, { dueDate, completed })`. For tests that depend on "today", call `page.clock.setFixedTime(new Date(2026, 10, 14, 12))` before `page.goto`. Locators come from contracts/calendar-page-ui.md. Run on desktop and phone: `AC3: /calendar with no month shows the current month heading "November 2026" and h1 "Calendar"`, `AC3: column headers are Mon, Tue, Wed, Thu, Fri, Sat, Sun in order`, `AC3: the grid for November 2026 has 6 week rows and its first cell is 2026-10-26 marked data-outside`, `AC3: a todo due 2026-11-14 appears in td[data-date="2026-11-14"] and in no other cell`, `AC3: a todo without a due date does not appear anywhere on the calendar`, `AC3: two todos due on the same day both appear in that cell`, `AC3: a todo due on an adjacent-month day (2026-10-31) is not shown in the November grid's outside cell`, `AC3: a long title wraps inside its cell with no horizontal scroll and is fully visible` (`scrollWidth <= clientWidth`), `AC3: the calendar has a "Todos" link to / and the home page "Calendar" link reaches /calendar` (FR-014), `AC3: titles with markup are shown as plain text`, `AC5: today's cell 2026-11-14 has aria-current="date" and no other cell does`, `AC5: a completed todo's title is struck through (text-decoration-line line-through, data-completed) and a not-completed one is not`, `AC3: a todo due 2026-11-14 stays in that cell in America/Los_Angeles and Pacific/Kiritimati` (`test.use({ timezoneId })`; SC-004) (AC3, AC5; FR-005, FR-006, FR-009, FR-010, FR-013, FR-014)

### Implementation for User Story 2

- [X] T017 [US2] Create the server page `todo-cal/src/app/(frontend)/calendar/page.tsx` per plan.md "Server page" and research.md R4. Use `export const dynamic = 'force-dynamic'` and `const { month } = await searchParams` (take the first value if it is an array). Call the Local API `payload.find({ collection: 'todos', where: { dueDate: { exists: true } }, sort: ['dueDate', 'createdAt', 'id'], limit: 0, pagination: false })`. Pass only `{ id, title, completed, dueDate }` (data-model.md `Todo.dueDate`) and the raw `month` string to `CalendarView`. Render h1 `Calendar` and a `Todos` link to `/` (AC3; FR-005, FR-014, FR-015)
- [X] T018 [US2] Create the client component `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx` (`'use client'`) per contracts/calendar-page-ui.md, research.md R2/R6 and data-model.md "Cell contents". Work out `today` with `todayIso(new Date())` in `useEffect` (the server never marks today). Resolve the shown month with `parseMonth(month)`; when that is `null`, show `Loading calendar…` until `today` is known, then show the month of `today`. Render h2 `monthLabel(ym)` with `id="calendar-heading"`, then a `<table aria-labelledby="calendar-heading">` with seven `<th scope="col">` (`Mon`…`Sun`, full names in `abbr`) and one `<tr>` per `buildMonthGrid(ym)` week. Each `<td data-date>` shows the day number. In-month cells get a `<ul>` of titles grouped by `dueDate` (oldest-added first); completed items get `data-completed` and a visually hidden ` (completed)`. Adjacent-month cells get `data-outside` and no list. The in-month cell equal to `today` gets `aria-current="date"` and `.is-today`. Titles are plain text (AC3, AC5; FR-005, FR-006, FR-009, FR-010)
- [X] T019 [US2] Add calendar styles to `todo-cal/src/app/(frontend)/styles.css`: a full-width table with `table-layout: fixed`, `overflow-wrap: anywhere` on titles (rows grow, nothing truncated), dimmed `[data-outside]` day numbers, a visible `.is-today` outline and bold number, `line-through` for `[data-completed]`, and a `.visually-hidden` helper if one does not exist yet. No horizontal scroll at 375px (AC3, AC5; FR-006, FR-013; Constitution VI)
- [X] T020 [US2] Run `pnpm typecheck`, `pnpm lint` and `pnpm test:e2e`. T016 must pass on `desktop` and `phone`, and US1/F1 tests must still pass (AC3, AC5)

**Checkpoint**: The current month's calendar works on its own. The Prev/Next links may exist but are not yet tested.

---

## Phase 5: User Story 3 - Move between months with a shareable URL (Priority: P2) — AC4 (+AC5)

**Goal**: The Previous/Next links move one month, crossing year boundaries, and the URL is `/calendar?month=YYYY-MM`. Loading that URL directly shows the month. Invalid params fall back to the current month.

**Independent Test**: Open `/calendar?month=2026-11`, press Next twice (December 2026, then January 2027, with matching URLs), reload, press Previous (December 2026), and open `/calendar?month=2026-12` directly to see a todo due 2026-12-25 in the 25th's cell.

### Tests for User Story 3 (write first, they must FAIL) ⚠️

- [X] T021 [US3] Add to `todo-cal/tests/e2e/calendar.spec.ts` a `test.describe('F2 US3 month navigation')` with `beforeEach(clearTodos)` and the clock fixed to 2026-11-14 local. Run on desktop and phone: `AC4: Next from ?month=2026-11 shows "December 2026" and URL /calendar?month=2026-12`, `AC4: Next from ?month=2026-12 shows "January 2027" and URL ?month=2027-01`, `AC4: Previous from ?month=2027-01 shows "December 2026" and URL ?month=2026-12`, `AC4: Next from /calendar (no param) goes to ?month=2026-12`, `AC4: opening /calendar?month=2026-12 directly shows a todo due 2026-12-25 in the 25th's cell, and it survives a reload` (scenario US3-4, also AC3), `AC4: invalid month params (2026-13, abc, empty, 2026-1) show the current month "November 2026" with status 200 and no error`, `AC4: Previous and Next links are at least 44×44px and have exact hrefs`, `AC5: no cell is marked today when the shown month is not the current month (?month=2026-12)` (AC4, AC5; FR-007, FR-008, FR-009, FR-013)

### Implementation for User Story 3

- [X] T022 [US3] Add the Previous/Next controls to `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx` per research.md R5 and contracts/calendar-page-ui.md. They are Next.js `<Link>`s with `aria-label` `Previous month` / `Next month` and visible text `‹ Prev` / `Next ›`, linking to `/calendar?month=${formatMonth(addMonths(shown, ∓1))}`. Render them only once the shown month is known (not during `Loading calendar…`). Make sure an invalid or missing `month` param never throws on the server or the client (AC4; FR-007, FR-008)
- [X] T023 [US3] Style the month navigation in `todo-cal/src/app/(frontend)/styles.css`: `min-width`/`min-height` 44px on the Prev/Next links, with the heading between them on one row that fits 375px without horizontal scroll (AC4; FR-013; Constitution VI)
- [X] T024 [US3] Run `pnpm typecheck`, `pnpm lint` and `pnpm test:e2e`. T021 must pass on `desktop` and `phone`, and all earlier tests must still pass (AC4, AC5)

**Checkpoint**: All three stories work independently and together.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Final gate and consistency across stories.

- [X] T025 [P] Review every new test title in `todo-cal/tests/unit/dueDate.test.ts`, `todo-cal/tests/unit/monthGrid.test.ts`, `todo-cal/tests/e2e/todos.spec.ts` and `todo-cal/tests/e2e/calendar.spec.ts`. Each must start with `ACn:`, and each of AC1–AC6 must have at least one test (AC6 itself is covered by T003 for the grid and by T011/T016/T021 for AC2–AC4 in Playwright). Fill any gap with a new test. Never skip or weaken a test (AC1–AC6; Constitution I/II)
- [X] T026 [P] Confirm `git status --short todo-cal/src/payload-types.ts todo-cal/src/migrations` is clean after `pnpm generate:types` (types match the committed schema), and that no `*.db` or `.env` is staged (AC1; Constitution III/IV)
- [X] T027 Walk through `specs/002-due-dates-calendar/quickstart.md` "Manual scenarios" 1–7 against `pnpm dev`, including the `curl` checks for `2026-02-30` (400) and `""` (201, `dueDate: null`) (AC1–AC5) — *Done headless, as approved: scenarios 1, 3–7 are covered by the Playwright desktop + phone suites (`todos.spec.ts` F2 US1, `calendar.spec.ts` F2 US2/US3, incl. LA/Kiritimati zones and 375px checks); scenario 2's curl checks were run against the production build (`2026-02-30` → 400, `""` → 201 with `dueDate: null`). No interactive browser walkthrough.*
- [X] T028 Run `scripts/checks.sh` from the repo root. It must pass in full (install, typecheck, lint, unit, Playwright desktop + phone, secret scan). If it fails, fix the cause, not the test (AC1–AC6; Constitution II)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: none.
- **Foundational (Phase 2)**: depends on Setup. T002∥T003 → T004∥T005 → T006 → T007 → T008 → T009. **Blocks all stories.**
- **US1 (Phase 3)**: depends on Phase 2 (T004, T006–T009).
- **US2 (Phase 4)**: depends on Phase 2 (T005, T008, T009). Independent of US1 in code (it seeds through the API), but T016's "Calendar" link check needs T013. Do US1 first or move that one assertion until after T013.
- **US3 (Phase 5)**: depends on US2 (T018, same `CalendarView.tsx`).
- **Polish (Phase 6)**: depends on all stories.

### Within Each User Story

- Test tasks first, and they must FAIL, then implementation, then the run/verify task.
- `styles.css` is touched by T014, T019 and T023, and `CalendarView.tsx` by T018 and T022. Do these in order, not in parallel.

### Parallel Opportunities

- T002 ∥ T003 (different unit test files); T004 ∥ T005 (different lib files).
- T010 ∥ T011 are in the same file but in separate `describe` blocks. Mark them [P] only if one person writes them, otherwise do them one after the other.
- Once Phase 2 is done, US1 (T010–T015) and US2 (T016–T019) can go in parallel, since they touch different files apart from `styles.css` (merge with care).
- T025 ∥ T026.

---

## Parallel Example: Phase 2

```bash
Task: "T002 Write unit tests in todo-cal/tests/unit/dueDate.test.ts"
Task: "T003 Write unit tests in todo-cal/tests/unit/monthGrid.test.ts"
# then
Task: "T004 Create todo-cal/src/lib/dueDate.ts"
Task: "T005 Create todo-cal/src/lib/monthGrid.ts"
```

## Parallel Example: User Story 1 ∥ User Story 2 (after Phase 2)

```bash
Task: "T010/T011 F2 US1 tests in todo-cal/tests/e2e/todos.spec.ts"
Task: "T016 F2 US2 tests in todo-cal/tests/e2e/calendar.spec.ts"
Task: "T012 TodoList.tsx due-date input"
Task: "T017 calendar/page.tsx server page"
```

---

## Implementation Strategy

### MVP First (User Story 1)

1. Phase 1 → Phase 2 (schema + migration + pure modules, with AC6 unit tests green).
2. Phase 3 (US1): todos carry and show due dates. **STOP and VALIDATE** with T015.

### Incremental Delivery

1. Setup + Foundational → AC1 schema and AC6 grid logic done.
2. + US1 → AC1, AC2 (MVP).
3. + US2 → AC3, AC5 (current-month calendar).
4. + US3 → AC4 (+ AC5 non-current month).
5. Polish → `scripts/checks.sh` green.

---

## AC Coverage Matrix

| AC | Implementation | Unit tests | Playwright (desktop + phone) |
|---|---|---|---|
| AC1 | T004, T006, T007 (migration), T008, T012 | T002 | T010 |
| AC2 | T012, T013, T014 | — | T011 |
| AC3 | T005, T017, T018, T019 | T003 (`monthLabel`) | T016, T021 (direct load) |
| AC4 | T005, T022, T023 | T003 (`parseMonth`, `addMonths`, `formatMonth`) | T021 |
| AC5 | T005 (`todayIso`), T018, T019 | T003 (`todayIso`) | T016, T021 |
| AC6 | T005 | T003 | T011, T016, T021 (AC2–AC4 journeys) |

## Notes

- Out of scope: editing a due date in the UI, week/day views, drag and drop, time of day, overdue highlighting, reminders, recurring todos, sharing, deployment.
- Schema change → T006–T008 in one commit with the migration.
- Commit after each task or logical group. Do not push or open a PR.
