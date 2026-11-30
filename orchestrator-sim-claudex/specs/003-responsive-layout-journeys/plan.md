# Responsive layout and end-to-end journeys Implementation Plan

**Goal:** The list and calendar pages share a header with navigation, fit a 375px phone without horizontal scroll, have 44×44px touch targets at phone size, and are proven by add/complete/delete journeys at desktop and phone sizes.

**Architecture:** A client `SiteHeader` (uses `usePathname` for `aria-current`) is rendered by the frontend layout, so it appears on `/` and `/calendar` only (not `/admin`). Responsiveness is CSS at the existing `max-width: 600px` breakpoint in `styles.css`. On the calendar, phone cells render a count and a full-cell button; tapping selects the day (local React state in `CalendarView`) and a panel under the grid lists that day's todos in full. Desktop cells are unchanged. No data model change.

**Tech Stack:** Next.js (TypeScript), Payload CMS v3, SQLite, pnpm, Vitest (`tests/int/**/*.int.spec.ts`, jsdom), Playwright (`desktop-chromium`, `phone-chromium` Pixel 7, `desktop-webkit`, `phone-webkit` iPhone 14).

**Spec:** `specs/003-responsive-layout-journeys/spec.md` (Clarifications D18-D22 apply; `decisions.md` wins if present). App folder: `todo-cal/`. Run all commands from `todo-cal/` after `set -a; . ./.env; set +a`.

## Global Constraints

- Header on every frontend page: links `Todos` (`/`) and `Calendar` (`/calendar`) inside `<nav aria-label="Main">`; the active link has `aria-current="page"` plus a visual style and stays a link. Not shown on Payload `/admin`. (AC1, FR-001, FR-002, D21, D22)
- Phone = viewport width ≤ 600px (CSS `@media (max-width: 600px)`); layout assertions use exactly 375px wide. At 375px `document.documentElement.scrollWidth <= window.innerWidth` on `/` and `/calendar`, with long unbroken titles and a busy day. (AC2, FR-003)
- Phone only: calendar day cells show a todo count (`N todos` / `1 todo`; no count text for an empty day) instead of titles; each day cell holds a `<button>` named `<D Month YYYY>, <count label>` (e.g. `12 December 2026, 6 todos`; empty day: `13 December 2026, No todos`). Tapping selects the day and shows a panel under the grid: `<section aria-label="Todos for 12 December 2026">` with every title in full (`<ul role="list">`; completed titles in `<s className="done">`) or the text `No todos on this day.` Selection is local state, not in the URL; no hover dependence. Desktop cells keep showing full titles and have no button or panel. This overrides F2 FR-015 at phone width only. (AC2, FR-004, D18, D19)
- At phone width these have a box of at least 44×44px: todo checkbox, Delete, Add submit, month `Previous month`/`Next month` links, `Today` button, header nav links, calendar day-cell buttons. (AC3, FR-005, D20)
- Existing F1-F2 tests keep passing at all four projects; only F2 tests that assert full titles inside calendar cells at phone width change (Task 3). (FR-008)
- New e2e tests use role/label locators, run in all four projects, no retries, no `.only`/`.skip`; use `data-hydrated="true"` and `page.clock.setFixedTime(new Date(2026, 11, 15, 12))` as F2 does. (FR-009)
- No schema change, so no migration. No `pnpm install`/`add`, no network. Do not change `harness/`. Never commit `.env`, `*.db`, `.next`, `test-results`.

## Review Focus

1. A 80-character title with no spaces on `/` and on a calendar day, and a day with 6+ todos, at 375px: no horizontal scroll — Tasks 3, 4, 5.
2. Selecting a day and then going to another month (Previous/Next/Today): the old day's panel must not linger or show wrong todos — Task 3.
3. Tapping a day with no todos shows `No todos on this day.` rather than an empty or broken panel; tapping a second day replaces the first panel — Task 3.
4. Titles containing HTML (`<b>bold</b>`) show as literal text in the panel and the list — Task 3.
5. Header current-page marking on `/calendar?month=2026-12` (query string) and after navigating between pages with the header; disabled previous/next at 1900-01 / 2100-12 stay out of the 44px assertion because they are not links — Tasks 1, 4.

---

### Task 1: Shared header and navigation

Serves AC1; FR-001, FR-002, D21, D22.

**Files:**
- Create: `todo-cal/src/app/(frontend)/SiteHeader.tsx`
- Modify: `todo-cal/src/app/(frontend)/layout.tsx` (render `<SiteHeader />` above `<main>`), `todo-cal/src/app/(frontend)/page.tsx` and `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx` (remove the old `page-links` blocks with the `Calendar` and `Todos` links), `todo-cal/src/app/(frontend)/styles.css` (header styles)
- Test: `todo-cal/tests/int/siteHeader.int.spec.ts`, `todo-cal/tests/e2e/header.e2e.spec.ts`; Modify: `todo-cal/tests/e2e/calendar-nav.e2e.spec.ts` (the link clicks around line 110 must use the header's `Calendar` and `Todos` links, not the removed in-page ones)

**Interfaces:**
- Produces: `export function SiteHeader(): JSX.Element` (client component, `'use client'`); header class `site-header`; links named exactly `Todos` and `Calendar`.

- [ ] **Step 1: Write failing unit test** `siteHeader.int.spec.ts` (mock `next/navigation` `usePathname`; use `React.createElement`, no JSX in `.ts`): with pathname `/` the `Todos` link has `aria-current="page"` and `Calendar` has none; with `/calendar` the reverse; both links have `href` `/` and `/calendar`; the nav has accessible name `Main`.
- [ ] **Step 2: Write failing e2e test** `header.e2e.spec.ts`: `test('header links move between list and calendar')`: on `/` assert `getByRole('navigation', { name: 'Main' })` visible, `Todos` link has `aria-current` `page`; click `Calendar` link, expect URL matching `/calendar` and the nav visible with `Calendar` `aria-current` `page`; click `Todos` link, expect URL path `/`. `test('header is present on a non-current month')`: `goto('/calendar?month=2026-12')`, nav visible, `Calendar` link `aria-current` `page`.
- [ ] **Step 3: Run** `pnpm test:unit -- siteHeader` and `pnpm build && pnpm exec playwright test header` — Expected: FAIL (no header).
- [ ] **Step 4: Implement `SiteHeader`** with `next/link` (`prefetch={false}` on the Calendar link, as the old link had, because of a WebKit reload race) and `usePathname()`; active = pathname equals the link's path (`/calendar` for Calendar). Update layout, remove the old in-page links (and their `.page-links` CSS), add header styles (flex row, gap, active link bold/underlined/different colour). Fix `calendar-nav.e2e.spec.ts` to use the header links.
- [ ] **Step 5: Run** `pnpm typecheck && pnpm lint && pnpm test:unit` and `pnpm build && pnpm test:e2e` — Expected: all PASS in all four projects.
- [ ] **Step 6: Commit** `git add -A todo-cal/src todo-cal/tests && git commit -m "feat: shared header with navigation"`

---

### Task 2: Todo count label helper

Serves AC2; FR-004, D18.

**Files:**
- Modify: `todo-cal/src/lib/calendar.ts`
- Test: `todo-cal/tests/int/calendar.int.spec.ts`

**Interfaces:**
- Produces: `export function todoCountLabel(count: number): string` returning `No todos` for 0, `1 todo` for 1, `${count} todos` otherwise.

- [ ] **Step 1: Write failing test** `todoCountLabel` in `calendar.int.spec.ts`: `(0)` → `No todos`, `(1)` → `1 todo`, `(2)` → `2 todos`, `(12)` → `12 todos`.
- [ ] **Step 2: Run** `pnpm test:unit -- calendar` — Expected: FAIL (not exported).
- [ ] **Step 3: Implement `todoCountLabel` in `src/lib/calendar.ts`.**
- [ ] **Step 4: Run** `pnpm test:unit -- calendar` — Expected: PASS.
- [ ] **Step 5: Commit** `git add todo-cal/src/lib/calendar.ts todo-cal/tests/int/calendar.int.spec.ts && git commit -m "feat: todo count label"`

---

### Task 3: Phone calendar day selection and panel

Serves AC2; FR-004, FR-008, D18, D19.

**Files:**
- Modify: `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx`, `todo-cal/src/app/(frontend)/styles.css`, `todo-cal/tests/e2e/calendar.e2e.spec.ts`, `todo-cal/tests/e2e/calendar-nav.e2e.spec.ts` and any other F2 e2e spec that reads cell titles
- Create: `todo-cal/tests/helpers/phone.ts`
- Test: `todo-cal/tests/e2e/calendar-phone.e2e.spec.ts`

**Interfaces:**
- Consumes: `todoCountLabel` (Task 2); `monthLabel`, `GridDay` from `src/lib/calendar.ts`.
- Produces: `export function isPhone(testInfo: TestInfo): boolean` in `tests/helpers/phone.ts` (true when `testInfo.project.name` starts with `phone`); in `CalendarView`, state `selectedDate: string | undefined`; each `<td>` contains a `<button type="button" className="day-select" aria-pressed={selected}>` named `<D Month YYYY>, <todoCountLabel>`, a `<span className="day-count">` with the count text (empty day: none), and the existing `<ul>` (hidden by CSS at ≤600px). The panel renders only when `selectedDate` is a date in the current `weeks`, so a month change drops it.

- [ ] **Step 1: Write failing e2e tests** in `calendar-phone.e2e.spec.ts`, skipped by project via `test.skip(!isPhone(testInfo), ...)` only for the phone-only tests (this is project targeting, not skipping coverage; desktop counterpart is the last test). Seed with clock fixed to 2026-12-15 (see F2 spec). Tests:
  - `phone cell shows a count and tapping a day shows its todos in full`: seed 6 todos on `2026-12-12` (titles `First`, `'x'.repeat(80)`, `<b>bold</b>`, `Fourth`, `Fifth`, `Sixth`; last one completed) and open `/calendar?month=2026-12`; the button `12 December 2026, 6 todos` is visible; the table shows no titles (`getByText('Fourth', { exact: true })` count 0 before tapping); click the button; `getByRole('region', { name: 'Todos for 12 December 2026' })` lists all six titles in order, `Sixth` has `text-decoration-line` `line-through`, no `<b>` element exists in the panel, `aria-pressed` is `true` on the button.
  - `phone tapping another day replaces the panel; empty day says so`: after the above, click `13 December 2026, No todos`; the `12 December` region has count 0; `Todos for 13 December 2026` region contains `No todos on this day.`.
  - `phone selection is dropped when the month changes`: select a day, click `Next month`; expect no region named `/^Todos for/`.
  - `desktop cells keep full titles and have no day buttons`, skipped on phone: seed the same, assert `getByRole('cell', { name: /^12 December 2026\b/ }).getByRole('listitem')` has the six titles and `getByRole('button', { name: /^\d+ December 2026,/ })` count is 0.
- [ ] **Step 2: Update F2 e2e specs for D18.** In `tests/e2e/calendar.e2e.spec.ts` and any other spec asserting titles inside cells: add `tests/helpers/phone.ts`; where a test asserts cell listitems/titles, keep the assertion as is on desktop and on phone replace it with: click the day's button (`getByRole('button', { name: /^5 December 2026,/ })`) and assert the same titles/strike-through in the `Todos for 5 December 2026` region. Do not delete or weaken any assertion; the busy-cell test (`shows every title in a busy cell and fits the viewport`) keeps its overflow assertion on both and uses the panel for titles on phone.
- [ ] **Step 3: Run** `pnpm build && pnpm exec playwright test calendar` — Expected: FAIL (no buttons/panel).
- [ ] **Step 4: Implement in `CalendarView`.** Add the button, count span and panel (`<section aria-label={`Todos for ${day} ${monthLabel}`}>` after the `<table>`); the cell's visually hidden date text stays so F2 cell locators still match. Button `onClick` sets `selectedDate`. CSS: outside `@media (max-width: 600px)` set `.day-select`, `.day-count`, `.day-panel` to `display: none`; inside it hide the cell `ul`, make `.day-select` fill the cell (`width: 100%`, `min-height: 2.75rem`, transparent background, dark text, no border), show `.day-count`, style the selected button (outline), and show the panel with `overflow-wrap: anywhere` and `white-space: pre-wrap`. At ≤600px, `.calendar-page` side padding `0.5rem`.
- [ ] **Step 5: Run** `pnpm typecheck && pnpm lint && pnpm test:unit` and `pnpm build && pnpm test:e2e` — Expected: all PASS in four projects.
- [ ] **Step 6: Commit** `git add -A todo-cal/src todo-cal/tests && git commit -m "feat: phone calendar day selection"`

---

### Task 4: Touch targets and no overflow on phone

Serves AC2, AC3; FR-003, FR-005, D20.

**Files:**
- Modify: `todo-cal/src/app/(frontend)/styles.css` (inside/next to the existing `@media (max-width: 600px)` block)
- Test: `todo-cal/tests/e2e/layout.e2e.spec.ts`

**Interfaces:**
- Consumes: `isPhone` (Task 3), header links (Task 1), day buttons (Task 3).

- [ ] **Step 1: Write failing e2e tests** in `layout.e2e.spec.ts` (clock fixed to 2026-12-15; each phone-only test starts `test.skip(!isPhone(testInfo), 'phone layout')`; `test.use({ viewport: { width: 375, height: 800 } })` for the describe block so width is exactly 375):
  - `list page has no horizontal overflow at 375px`: seed titles `'x'.repeat(80)`, `Pay rent` with due date `2026-12-05`, and six more short todos; open `/`; assert `scrollWidth <= innerWidth` via `page.evaluate`.
  - `calendar has no horizontal overflow at 375px`: seed six todos on `2026-12-12` (one `'x'.repeat(80)`); open `/calendar?month=2026-12`; assert no overflow; click the `12 December 2026, 6 todos` button and assert no overflow again; click `Next month` and assert no overflow.
  - `touch targets are at least 44x44 on the list page`: with a seeded todo, for each of `getByRole('checkbox')`, `getByRole('button', { name: /^Delete:/ })`, `getByRole('button', { name: 'Add', exact: true })`, `getByRole('link', { name: 'Todos', exact: true })`, `getByRole('link', { name: 'Calendar', exact: true })`: `boundingBox()` width ≥ 44 and height ≥ 44.
  - `touch targets are at least 44x44 on the calendar`: same for header links, `Previous month` and `Next month` links, `Today` button, and every `getByRole('button', { name: /^\d+ \w+ 2026,/ })` (assert the count is 35 or more and each box ≥ 44×44).
- [ ] **Step 2: Run** `pnpm build && pnpm exec playwright test layout --project=phone-chromium --project=phone-webkit` — Expected: FAIL on the 44px tests (checkbox 20px, header links) and any overflow.
- [ ] **Step 3: Implement CSS** at ≤600px: `.todo-check input` `width`/`height` `2.75rem`; `.todos button`, `.add-todo button` `min-height: 2.75rem; min-width: 2.75rem`; `.site-header a` and `.calendar-controls a`, `.calendar-controls button` `display: inline-flex; align-items: center; justify-content: center; min-height: 2.75rem; min-width: 2.75rem; padding: 0 0.75rem; box-sizing: border-box`; `.todos li` `gap` ≤ `0.5rem`, `.todo-page` `overflow-wrap: anywhere`; `.todo-details` and the calendar table `min-width: 0`/`table-layout: fixed` so nothing exceeds 375px; reduce `.calendar-page th` font size to `0.75rem`.
- [ ] **Step 4: Run** `pnpm build && pnpm test:e2e` — Expected: PASS in all four projects (desktop projects skip the phone-only tests by design).
- [ ] **Step 5: Commit** `git add -A todo-cal/src todo-cal/tests && git commit -m "feat: phone touch targets and overflow guard"`

---

### Task 5: Add, complete, delete journeys

Serves AC4; FR-006, FR-009, SC-004.

**Files:**
- Create: `todo-cal/tests/e2e/journey.e2e.spec.ts`
- Modify: `todo-cal/tests/helpers/phone.ts` only if a shared helper is needed

**Interfaces:**
- Consumes: `resetTodos`, `isPhone`, header links, day button and panel (Task 3).
- Produces: in the spec, `async function calendarDay(page, testInfo): Promise<Locator>` that opens `/calendar` via the header `Calendar` link, waits for `[data-hydrated="true"]`, and returns the Locator holding that day's titles: on desktop the cell `getByRole('cell', { name: /^15 December 2026\b/ })`, on phone it clicks the button `getByRole('button', { name: /^15 December 2026,/ })` and returns `getByRole('region', { name: 'Todos for 15 December 2026' })`.

- [ ] **Step 1: Write the tests** (they should pass once Tasks 1-4 exist; the red step is that the file is new and the full run before it has no journey coverage). One `test.describe.serial`-free file with `beforeEach`: `resetTodos()`, `page.clock.setFixedTime(new Date(2026, 11, 15, 12))`, `goto('/')`, wait for hydration. Tests, each running in all four projects:
  - `journey: add a todo with a due date and see it in the list and on the calendar`: fill label `Title` with `Journey todo`, label `Due date` with `2026-12-15`, click button `Add`; expect list item text `Journey todo` and `Due 2026-12-15`; `calendarDay` locator contains text `Journey todo` and the month heading `December 2026` is visible.
  - `journey: complete it and see it struck through in both places`: add as above; check `getByRole('checkbox', { name: 'Complete: Journey todo' })`; expect the list title `getByText('Journey todo', { exact: true })` has `text-decoration-line` `line-through`; open calendar via `calendarDay`; its `getByText('Journey todo', { exact: true })` has `text-decoration-line` `line-through`.
  - `journey: delete it and see it gone from both places`: add; click button `Delete: Journey todo`; expect `getByText('Journey todo')` count 0 and `No todos yet` visible; open calendar via `calendarDay`; expect `getByText('Journey todo')` count 0 on the page.
- [ ] **Step 2: Run** `pnpm build && pnpm exec playwright test journey --repeat-each=3` — Expected: PASS in all four projects, all repeats, no retries.
- [ ] **Step 3: Commit** `git add todo-cal/tests && git commit -m "test: add, complete, delete journeys at desktop and phone"`

---

### Task 6: Full verification

Serves AC1-AC5; FR-008, SC-001 to SC-004.

**Files:**
- Modify: `specs/003-responsive-layout-journeys/plan.md` (tick the checkboxes of all tasks as each is verified)

- [ ] **Step 1: Run** `pnpm typecheck && pnpm lint && pnpm migrate && pnpm test:unit` — Expected: all PASS.
- [ ] **Step 2: Run** `pnpm build && pnpm test:e2e` — Expected: every spec PASS in `desktop-chromium`, `phone-chromium`, `desktop-webkit`, `phone-webkit`, zero retries.
- [ ] **Step 3: Run** `pnpm exec playwright test --repeat-each=3` — Expected: PASS (no flake).
- [ ] **Step 4: Run** `git status --short` from the repository folder — Expected: no `.env`, `*.db`, `.next` or `test-results` entries staged or untracked-to-add.
- [ ] **Step 5: Commit** any remaining plan tick changes `git add specs/003-responsive-layout-journeys/plan.md && git commit -m "docs: F3 plan complete"`
