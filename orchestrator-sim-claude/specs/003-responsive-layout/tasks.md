---

description: "Task list for 003-responsive-layout (GitHub issue #7)"
---

# Tasks: Responsive layout and desktop/phone journeys

**Input**: Design documents from `specs/003-responsive-layout/` (spec.md, plan.md, research.md, data-model.md, contracts/, quickstart.md)

**Prerequisites**: plan.md, spec.md, research.md (R1–R12), data-model.md, contracts/shared-header-ui.md, contracts/calendar-page-ui.md, contracts/home-page-ui.md

**Tests**: REQUIRED. AC4 and AC5 ask for them, and so does Constitution II. Every AC has at least one unit test (where there is browser-free logic) and at least one Playwright test, and each test title starts with its F3 `ACn:`. New e2e tests go in `test.describe('F3 …')` blocks so they are not confused with F1/F2 `ACn:` tests. `playwright.config.ts` runs every spec in `todo-cal/tests/e2e/` under **both** the `desktop` (1280px) and `phone` (Pixel 7, 412px) projects, plus `phone-webkit` in CI. Do **not** filter the new specs to one project. An e2e task is done only when its tests pass on `desktop` **and** `phone`. Where behaviour differs by size, the test branches on `isPhoneWidth(page)` (viewport width < 600) and asserts both branches. Write each test task before the implementation it covers, and check that it FAILS first.

**Schema / migration**: None. FR-011 and data-model.md say F3 changes no collection, field or access rule, so there is **no migration** and no `payload-types.ts` regeneration. T026 checks that this is still true. If any task turns out to need a schema change, stop: that is out of scope and needs a spec change, not a silent migration.

**Organization**: Tasks are grouped by user story. Every task cites the AC(s) it serves. All paths are relative to the repo root. Run commands from `todo-cal/`.

## Format: `[ID] [P?] [Story] Description (ACn)`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: The user story the task belongs to (US1–US3)

## Exact strings (from contracts/; tests rely on them)

Header: `banner` (`header.site-header`) · app name `span.site-name` `Todo + Calendar` (not a heading) · `navigation` named `Main` · links `Todos` → `/`, `Calendar` → `/calendar` · `aria-current="page"`
Calendar: day link `a.calendar-day-link`, `aria-label` `14 November 2026` / `14 November 2026, 1 todo` / `14 November 2026, 3 todos` · `href="/calendar?month=2026-11&day=2026-11-14"` · count `span.calendar-count[aria-hidden="true"]` · selected link `aria-current="true"`, `td.is-selected` · panel `section.day-panel` region, h3 `Todos on 14 November 2026` · empty text `No todos on this day.` · completed panel item `li[data-completed]` with visually hidden ` (completed)`
Unchanged (F1/F2): h1 `Todo + Calendar` on `/`, h1 `Calendar` on `/calendar`, a single h2 (month), a single `[aria-current="date"]`, links `Previous month` / `Next month`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Confirm a green baseline before any change.

- [X] T001 Run `pnpm install`, `pnpm typecheck`, `pnpm lint`, `pnpm test:unit` and `pnpm test:e2e` in `todo-cal/` to confirm the F1/F2 baseline is green in `desktop` and `phone`. Create `todo-cal/.env` from `todo-cal/.env.example` with a random `PAYLOAD_SECRET` if it is missing, and never commit it (AC1–AC5 baseline; Constitution II/IV)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: The shared e2e layout helpers that the AC2, AC3, AC4 and AC5 tests all use.

**⚠️ CRITICAL**: No user story test work can begin until this phase is complete.

- [X] T002 Create `todo-cal/tests/e2e/helpers/layout.ts` (plan.md "Source Code", research.md R9–R11) exporting: `expectNoHorizontalScroll(page)`, which asserts `document.documentElement.scrollWidth <= document.documentElement.clientWidth`; `expectMinTarget(locator, min = 44)`, which asserts `boundingBox()` width and height are each ≥ `min` and reports the element and its size on failure; `isPhoneWidth(page)`, which returns `page.viewportSize()!.width < 600`; `setPhone375(page)`, which calls `page.setViewportSize({ width: 375, height: 812 })`; and `fixClock(page)`, which calls `page.clock.setFixedTime(new Date(2026, 10, 14, 12))` (local time). No test titles live here (helpers for AC2, AC3, AC4, AC5)

**Checkpoint**: The helper compiles (`pnpm typecheck`), and the existing suites are unchanged and green.

---

## Phase 3: User Story 1 - Move between the list and the calendar from any page (Priority: P1) 🎯 MVP — AC1

**Goal**: One shared header with `Todos` and `Calendar` links on every frontend page, with the current page marked. It replaces the per-page `nav.app-nav` links.

**Independent Test**: Open `/`, `/calendar` and `/calendar?month=2026-12`. Each shows one banner with both links; the current one has `aria-current="page"`; each link reaches its page; at 375px both links are visible and each is ≥ 44×44px.

### Tests for User Story 1 (write first, must FAIL)

- [X] T003 [P] [US1] Write unit tests in `todo-cal/tests/unit/nav.test.ts` for `isCurrentPath(pathname, href)` and `NAV_LINKS` per contracts/shared-header-ui.md "Rules" and research.md R2: `AC1: "/" is current only on "/"` (false for `/calendar`), `AC1: "/calendar" is current on "/calendar" and "/calendar/anything"`, `AC1: "/calendar" is not current on "/" or "/calendarx"`, `AC1: NAV_LINKS are Todos → / and Calendar → /calendar in that order` (AC1; FR-001, FR-002)
- [X] T004 [P] [US1] Write Playwright tests in a `test.describe('F3 shared header', …)` block in the new file `todo-cal/tests/e2e/layout.spec.ts`, running in `desktop` and `phone`: `AC1: every page shows one shared header with Todos and Calendar links` (for `/`, `/calendar`, `/calendar?month=2026-12`: exactly one `banner`, a `navigation` named `Main` inside it, links `Todos` `href="/"` and `Calendar` `href="/calendar"`, `Todo + Calendar` text not a heading, exactly one `h1` with the page's existing text); `AC1: the current page link is marked aria-current="page"` (only `Todos` on `/`, only `Calendar` on both calendar URLs, exactly one per page, plus a visible non-colour marker such as a computed `font-weight` or `text-decoration` difference); `AC1: header links move between the list and the calendar` (click `Calendar` → URL `/calendar`, h1 `Calendar`; click `Todos` → URL `/`, h1 `Todo + Calendar`); `AC1: at 375px the header fits with both links visible and each link at least 44×44` (use `setPhone375`, `expectNoHorizontalScroll` and `expectMinTarget` on both links, and assert both links are `toBeVisible()` and the banner box right edge ≤ 375) (AC1, AC3; FR-001–FR-003). Depends on T002

### Implementation for User Story 1

- [X] T005 [P] [US1] Create the pure module `todo-cal/src/lib/nav.ts` (no React/Next imports) exporting `NAV_LINKS = [{ label: 'Todos', href: '/' }, { label: 'Calendar', href: '/calendar' }] as const` and `isCurrentPath(pathname: string, href: string): boolean` with the rule in contracts/shared-header-ui.md "Rules". Make T003 pass (AC1; FR-002)
- [X] T006 [US1] Create the client component `todo-cal/src/app/(frontend)/SiteHeader.tsx` (`'use client'`) per research.md R1/R2 and contracts/shared-header-ui.md: `<header className="site-header"><span className="site-name">Todo + Calendar</span><nav aria-label="Main">` with one Next `Link` per `NAV_LINKS` entry, `aria-current={isCurrentPath(usePathname(), href) ? 'page' : undefined}`. The app name must not be a heading (AC1; FR-001, FR-002). Depends on T005
- [X] T007 [US1] Render `<SiteHeader />` once in `todo-cal/src/app/(frontend)/layout.tsx` as the first child of `<body>`, before `{children}`, so every frontend page and query variant gets it. Leave the `(payload)` admin layout untouched (AC1; FR-001). Depends on T006
- [X] T008 [US1] Remove the per-page `nav.app-nav` "Calendar" link from `todo-cal/src/app/(frontend)/page.tsx` and the "Todos" link row from `todo-cal/src/app/(frontend)/calendar/page.tsx`, keeping each page's `<h1>` unchanged (contracts/home-page-ui.md, contracts/calendar-page-ui.md "URL"). Existing F1/F2 link tests (`getByRole('link', { name: 'Calendar' | 'Todos', exact: true })`) must keep passing unchanged because the header now holds those links (AC1; FR-001, FR-008). Depends on T007
- [X] T009 [US1] Style the header in `todo-cal/src/app/(frontend)/styles.css` (plan.md "Design Notes" › Header, research.md R9): `.site-header` uses `display:flex; flex-wrap:wrap; align-items:center; justify-content:space-between` inside the same max-width as `.app`. Header links get `display:inline-flex; align-items:center; justify-content:center; min-width:44px; min-height:44px` with padding. `[aria-current="page"]` gets a non-colour marker (bold + underline) as well as a colour. Remove the now-unused `.app-nav` rules. Make T004 pass in `desktop` and `phone` (AC1, AC3; FR-002, FR-003). Depends on T008

**Checkpoint**: T003 and T004 pass, and the F1/F2 suites are still green in `desktop` and `phone`.

---

## Phase 4: User Story 2 - Use the app comfortably on a phone (Priority: P1) — AC2, AC3, AC5

**Goal**: At 375px neither page scrolls sideways. Phone-size calendar cells show a count, and every in-month day is a link that opens a day panel (`?day=`) at every size. All listed controls are ≥ 44×44px.

**Independent Test**: At 375px, open `/` with a 200-char unbroken dated todo and `/calendar?month=2026-11` with three todos on 14 November. Neither page scrolls sideways, the 14th shows `3`, tapping it opens the panel with all three full titles, and every control measures ≥ 44×44.

### Tests for User Story 2 (write first, must FAIL)

- [X] T010 [P] [US2] Write unit tests in `todo-cal/tests/unit/dayPanel.test.ts` for the new `monthGrid.ts` helpers, per data-model.md "View state" (Selected day row) and research.md R6/R8: `AC2: parseSelectedDay accepts 2026-11-14 when November 2026 is shown`, `AC2: parseSelectedDay rejects a day in another month (2026-12-01 when November is shown)`, `AC2: parseSelectedDay rejects 2026-02-30, 2026-11-31, abc, '', undefined and 2026-11-1`, `AC2: parseSelectedDay checks only the first value of an array` (if the signature accepts `string | string[] | undefined`; otherwise the page normalises the array and this case is covered in T013), `AC2: dayLabel gives "14 November 2026" and "1 January 2027" (no leading zero)`, `AC2: dayLabel is the same when process.env.TZ is changed`, `AC2: dayHref gives /calendar?month=2026-11&day=2026-11-14` (AC2; FR-006)
- [X] T011 [P] [US2] Add Playwright tests in a `test.describe('F3 phone layout', …)` block in `todo-cal/tests/e2e/layout.spec.ts` (`beforeEach`: `clearTodos`, `fixClock`), running in `desktop` and `phone`. Seed with `createTodo(request, …, { dueDate })`. Tests: `AC2: at 375px the list does not scroll horizontally with a 200-character unbroken title` (`setPhone375`, seed a dated 200-char title, `expectNoHorizontalScroll` on `/`); `AC2: at 375px the calendar fits seven columns and shows a count instead of titles` (seed three todos on 2026-11-14, one with a 200-char title; open `/calendar?month=2026-11` at 375px; no horizontal scroll; all seven column headers visible inside the viewport; 6 week rows; `td[data-date="2026-11-14"] .calendar-count` is visible with text `3`; that cell's `listitem`s are still in the DOM but their list box is ≤ 1px (visually hidden); days with no todos have no `.calendar-count`); `AC2: tapping a day shows that day's todos in a panel and puts the day in the URL` (tap the 14th's day link → URL `/calendar?month=2026-11&day=2026-11-14`; region `Todos on 14 November 2026` lists all three full titles in order; a todo seeded `completed: true` has `data-completed` and computed `line-through`; the link has `aria-current="true"` and its `td` has class `is-selected`; the panel is in view; no horizontal scroll); `AC2: tapping an empty day shows the empty message` (`No todos on this day.`, no error); `AC2: outside-month cells have no day link`; `AC2: Previous/Next links omit day= and clear the selection` (from `?month=2026-11&day=2026-11-14`, `Next month` href is exactly `/calendar?month=2026-12`; after clicking it there is no panel and no `aria-current="true"`); `AC2: an invalid or other-month day= shows no panel and no error` (`?month=2026-11&day=2026-12-01`, `&day=abc`, `&day=2026-02-30`: HTTP 200, grid visible, no `Todos on` region); `AC2: a day link has an accessible name with the date and todo count` (`14 November 2026, 3 todos`, `15 November 2026`, and `, 1 todo` singular); `AC2: at desktop width cells still show titles and clicking a day opens the panel` (only when `!isPhoneWidth(page)`: titles visible in the cell, `.calendar-count` not visible, the click opens the same panel; in the `phone` project assert the phone branch instead: count visible, titles not visible-sized, tap opens the panel, so the test asserts something real in every project) (AC2; FR-004–FR-006, FR-008). Depends on T002
- [X] T012 [P] [US2] Add the AC3/AC5 tests in a `test.describe('F3 touch targets and overflow', …)` block in `todo-cal/tests/e2e/layout.spec.ts`, running in **every** project after `setPhone375` (research.md R9/R10, plan.md "AC5 test"). `AC3: at phone size every control is at least 44×44`: on `/` with one seeded todo, `expectMinTarget` on `label.todo-check` wrapping checkbox `Mark "<title>" complete`, button `Delete "<title>"`, button `Add`, and header links `Todos`/`Calendar`; on `/calendar?month=2026-11&day=2026-11-14`, `expectMinTarget` on `Previous month`, `Next month` and **every** in-month `a.calendar-day-link` (assert there are 30). `AC5: at 375px / and /calendar have no horizontal overflow and controls are at least 44px`: one test covering both pages with the seeds from plan.md "AC5 test" (`/` with a dated 200-char unbroken title; `/calendar?month=2026-11&day=2026-11-14` with three todos that day including the 200-char one, panel open), calling `expectNoHorizontalScroll` on each page and `expectMinTarget` on the same control set. Also assert the panel title's `scrollWidth <= clientWidth` (AC3, AC5; FR-007, FR-010). Depends on T002
- [X] T013 [US2] Update **only** the phone-width branch of `AC3: a long title wraps inside its cell with no horizontal scroll and is fully visible` in `todo-cal/tests/e2e/calendar.spec.ts` (line ~107), per research.md R12 and plan.md "Complexity Tracking". Keep every desktop-width assertion verbatim. At width < 600 replace "title visible inside the cell" with: no horizontal scroll, the cell's `.calendar-count` shows `1`, then select the day and assert that the full 200-char title is visible in the day panel with `scrollWidth <= clientWidth`, `scrollHeight <= clientHeight`, and its box inside the panel's box. The guarantees must be as strong as before, only moved. Do not change any other F1/F2 test. Note the change in the commit message (AC2; FR-008). Depends on T002

### Implementation for User Story 2

- [X] T014 [P] [US2] Add pure helpers to `todo-cal/src/lib/monthGrid.ts` per research.md R6/R8 and data-model.md "View state" (Selected day: `isRealIsoDate(day)` **and** `monthOf(day)` = shown month): `dayLabel(iso: string): string` (`"14 November 2026"`, using existing `MONTH_NAMES`, parsed from the string and never through a local-zone `Date`), `dayHref(shown: YearMonth, iso: string): string`, and `parseSelectedDay(raw: unknown, shown: YearMonth): string | null`. Reuse `isRealIsoDate` from `todo-cal/src/lib/dueDate.ts`. Make T010 pass (AC2; FR-006)
- [X] T015 [US2] In `todo-cal/src/app/(frontend)/calendar/page.tsx`, read `day` from `searchParams` the same way as `month` (first value if it is an array) and pass it raw to `<CalendarView todos month day />`. Still use the Payload Local API and add no new data path (data-model.md "View state"; Constitution III/V) (AC2; FR-006). Depends on T014
- [X] T016 [US2] Update `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx` cell markup per plan.md "Calendar cell markup" and research.md R4/R5. Each in-month `td` wraps its content in a Next `Link` (`scroll={false}`) `className="calendar-day-link"` with `href={dayHref(shown, date)}` and `aria-label` = `dayLabel(date)` + `, 1 todo` / `, N todos` when N > 0. Inside it go the day number, `<span className="calendar-count" aria-hidden="true">{N}</span>` only when N > 0, and the unchanged F2 `ul.calendar-todos`. Outside-month cells get no link. Compute `selected = shown ? parseSelectedDay(day, shown) : null`. The selected link gets `aria-current="true"`, and its `td` gets class `is-selected` (keep `is-today` / `aria-current="date"` on the `td` as in F2). Previous/Next hrefs stay `?month=` only (AC2; FR-005, FR-006). Depends on T015
- [X] T017 [US2] Add the day panel to `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx` per research.md R7 and contracts/calendar-page-ui.md. Render it after the `<table>` only when `selected`: `<section className="day-panel" aria-labelledby="day-panel-heading">` with `<h3 id="day-panel-heading">Todos on {dayLabel(selected)}</h3>`, then either `ul.day-panel-list` of `li` (full title as plain text, same order as the cell; completed → `data-completed` plus a visually hidden ` (completed)`) or `<p className="day-panel-empty">No todos on this day.</p>`. Add `useRef` + `useEffect([selected])` → `scrollIntoView({ block: 'nearest' })`. Do not add a second h2 (AC2; FR-006). Depends on T016
- [X] T018 [US2] Add the responsive calendar CSS to `todo-cal/src/app/(frontend)/styles.css` per plan.md "Breakpoint" and research.md R3/R4/R9/R10. `.calendar-day-link` gets `display:flex; flex-direction:column; width:100%; min-height:66px; color:inherit; text-decoration:none` and a `:focus-visible` outline. `.calendar-count { display:none }` at desktop. `td.is-selected` gets an outline distinct from today. `.day-panel` gets the list's `line-through` for `[data-completed]` and `overflow-wrap:anywhere`. Add one `@media (max-width: 599px)` block: show `.calendar-count` (centred, bold); visually hide `.calendar-todos` with the clip pattern (not `display:none`, research.md R4); give `td` `height:auto` and the link `min-height:44px`; set `.app` padding to `12px 8px`; reduce header link padding. Merge the existing `max-width: 480px` rules into this block. Keep `table-layout:fixed` and add `min-width:0` where flex children need it. Make T011, T012 and T013 pass in `desktop` and `phone` (AC2, AC3, AC5; FR-004, FR-005, FR-007). Depends on T017, T009
- [X] T019 [US2] Check that `todo-cal/src/app/(frontend)/TodoList.tsx` and the existing `.todo-check`, `.todo-delete`, `.todo-add` and `.calendar-nav` rules in `todo-cal/src/app/(frontend)/styles.css` already give ≥ 44×44 at 375px (research.md R9). Fix only the CSS if T012 shows a shortfall, and do not change behaviour. Make sure long titles on `/` use `overflow-wrap:anywhere` so the T011 list test passes (AC2, AC3, AC5; FR-004, FR-007). Depends on T018

**Checkpoint**: T010–T013 pass in `desktop` and `phone`, and all other F1/F2 tests are unchanged and green.

---

## Phase 5: User Story 3 - The full journey works at desktop and phone size (Priority: P1) — AC4

**Goal**: Add → see in list and calendar → complete → struck through in both → delete → gone from both, proven in `desktop` and `phone` (and in CI `phone-webkit`), using only the UI and header links.

**Independent Test**: `pnpm exec playwright test tests/e2e/journey.spec.ts` passes in both projects.

### Tests for User Story 3

- [X] T020 [US3] Write `todo-cal/tests/e2e/journey.spec.ts` with a `test.describe('F3 journey', …)` block (`beforeEach`: `clearTodos`, `fixClock`), running in `desktop`, `phone` and CI `phone-webkit` with no project filter (research.md R11, spec US3 scenarios 1–4). Use only UI actions (the add form with title `Journey todo` and due date `2026-11-14` in `Due date (optional)`, the checkbox, the `Delete "Journey todo"` button, and the header links `Calendar`/`Todos`). Never type URLs after the first `goto('/')`, except that clicking the day link is allowed. Three tests, each building its own state through the UI: `AC4a: add a todo with a due date and see it in the list and on the calendar` (list item with `time.todo-due[datetime="2026-11-14"]`; header `Calendar`; at desktop the title is a visible `listitem` in `td[data-date="2026-11-14"]`, at phone the cell's `.calendar-count` shows `1`; click/tap the day link → panel `Todos on 14 November 2026` lists `Journey todo`); `AC4b: complete it and see it struck through in the list and on the calendar` (add, tick the checkbox, list item has `line-through`; header `Calendar` → cell `li[data-completed]` and, after selecting the day, the panel item has `data-completed` and computed `line-through`); `AC4c: delete it and see it gone from the list and the calendar` (add, delete, list empty; header `Calendar` → the cell has no `listitem` and no `.calendar-count`; selecting the day shows `No todos on this day.`). Assert both size branches with `isPhoneWidth(page)` so each project checks its own presentation (AC4, AC1; FR-009). Depends on T002, and on T009 and T018 to pass

### Implementation for User Story 3

- [X] T021 [US3] Run `pnpm exec playwright test tests/e2e/journey.spec.ts` (builds the app) and confirm all three AC4 tests pass in `desktop` and `phone`. Also run it with `PW_WEBKIT=1` if WebKit is installed locally; otherwise CI covers it. If a test fails, fix the product code (`CalendarView.tsx`, `styles.css`, `SiteHeader.tsx`), never the assertion (AC4; FR-009; Constitution II). Depends on T020

**Checkpoint**: All three user stories pass on their own and together in both projects.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T022 [P] Run `pnpm lint` and `pnpm typecheck` in `todo-cal/` and fix any findings in the files touched by T002–T020, with no `eslint-disable` and no `any` (AC1–AC5; Constitution II)
- [X] T023 [P] Check accessibility by hand against contracts/: exactly one `h1` per page and one `h2` on `/calendar`, the panel heading is `h3`, the day links are keyboard-reachable (Tab + Enter opens the panel) with a visible `:focus-visible` outline, the current header link is marked by more than colour, and there is no hydration warning in the browser console on `/calendar` and `/calendar?month=2026-11&day=2026-11-14`. Fix any problem in `todo-cal/src/app/(frontend)/SiteHeader.tsx`, `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx` or `todo-cal/src/app/(frontend)/styles.css` (AC1, AC2)
- [X] T024 Walk through `specs/003-responsive-layout/quickstart.md` "Manual scenarios" 1–4 with `pnpm dev`, at 375×812 and at desktop width, and note any gap as a bug fix in the relevant file (AC1–AC4) — *Done via Playwright `desktop` + `phone` (layout.spec.ts, journey.spec.ts) per human approval: manual browser walkthroughs cannot run headless. No gaps found.*
- [X] T025 Check the test inventory with `grep -n "test('AC" todo-cal/tests/unit/nav.test.ts todo-cal/tests/unit/dayPanel.test.ts todo-cal/tests/e2e/layout.spec.ts todo-cal/tests/e2e/journey.spec.ts`. AC1, AC2, AC3, AC4a, AC4b, AC4c and AC5 must each have at least one e2e test, and AC1 and AC2 must each have unit tests. Confirm with `git diff master -- todo-cal/tests/e2e/calendar.spec.ts todo-cal/tests/e2e/todos.spec.ts` that the only change to F1/F2 tests is T013 (no `test.skip`, `.only`, deleted test or loosened assertion) (AC1–AC5; Constitution I/II)
- [X] T026 Confirm there is no schema change, so no migration is needed (FR-011, data-model.md "No schema change"): `git diff master --stat -- todo-cal/src/collections todo-cal/src/migrations todo-cal/src/payload-types.ts todo-cal/src/payload.config.ts` must be empty. If it is not, revert the change; a schema change is outside F3's scope (AC1–AC5; Constitution III)
- [X] T027 Run the full gate `scripts/checks.sh` from the repo root (frozen install, typecheck, lint, unit, Playwright `desktop` + `phone`, secret scan) and confirm it is green. Confirm that no `.env` or `*.db` file is staged. Commit with a clear message per user story (AC1–AC5; Constitution II/IV)

---

## Dependencies & Execution Order

### Phase dependencies

- **Setup (T001)** → **Foundational (T002)** → user stories.
- **US1 (T003–T009)** comes first because the header is the frame for US2's layout and is used by the US3 journey (spec US1 "Why this priority").
- **US2 (T010–T019)** can start its tests (T010–T013) once T002 is done, in parallel with US1. Its CSS task T018 depends on T009 (same `styles.css` file, and the header sizing is part of the AC3/AC5 measurements).
- **US3 (T020–T021)**: the test can be written once T002 is done; it passes only after T009 (header links) and T018 (count/panel) are done.
- **Polish (T022–T027)** comes after all stories.

### Story dependencies

- US1: independent.
- US2: independent in behaviour, but its AC3/AC5 tests also measure the header links, which come from US1.
- US3: needs US1 (header navigation) and US2 (day panel) to pass.

### Within each story

Tests first (they must fail) → pure `src/lib` helpers → page/server wiring → client components → CSS → run tests green.

### Same-file sequencing (not parallel)

- `todo-cal/tests/e2e/layout.spec.ts`: T004, T011 and T012 each add a separate `describe` block. They are marked [P] relative to the other stories' files, but if one person writes them, write them one after another to avoid edit conflicts.
- `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx`: T016 → T017.
- `todo-cal/src/app/(frontend)/styles.css`: T009 → T018 → T019.

---

## Parallel Examples

### User Story 1

```text
T003 tests/unit/nav.test.ts      ‖  T004 tests/e2e/layout.spec.ts (F3 shared header)
T005 src/lib/nav.ts              (then T006 → T007 → T008 → T009)
```

### User Story 2

```text
T010 tests/unit/dayPanel.test.ts ‖  T011/T012 tests/e2e/layout.spec.ts  ‖  T013 tests/e2e/calendar.spec.ts
T014 src/lib/monthGrid.ts        (can run alongside US1's T005–T008)
then T015 → T016 → T017 → T018 → T019
```

### User Story 3

```text
T020 tests/e2e/journey.spec.ts can be written alongside US2 implementation; T021 runs after T018
```

---

## Implementation Strategy

### MVP first (User Story 1)

1. T001–T002 (baseline + helpers).
2. T003–T009 (shared header). **Stop and validate**: AC1 tests green in `desktop` and `phone`, F1/F2 suites unchanged and green.

### Incremental delivery

1. + US2 (T010–T019): phone layout, count badges, day panel, 44px targets. AC2, AC3 and AC5 are green, and the R12 update to the F2 test is in.
2. + US3 (T020–T021): AC4 journeys green in both projects.
3. Polish (T022–T027): lint/typecheck, a11y, quickstart, test inventory, no-schema-change check, full `scripts/checks.sh` gate.

### AC → task coverage

| AC | Unit test | Playwright (desktop + phone) | Implementation |
|---|---|---|---|
| AC1 | T003 | T004, T020 (header navigation) | T005–T009 |
| AC2 | T010 | T011, T013 | T014–T019 |
| AC3 | n/a (no browser-free logic; sizes are CSS) | T004 (header links), T012 | T009, T018, T019 |
| AC4 (a, b, c) | n/a (pure UI journey; logic covered by T003/T010) | T020 | T021 (+ T009, T018) |
| AC5 | n/a (it is itself a Playwright requirement) | T012 | T018, T019 |
