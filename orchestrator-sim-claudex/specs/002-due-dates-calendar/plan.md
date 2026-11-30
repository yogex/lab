# Due dates and month calendar Implementation Plan

**Goal:** Todos can be given an optional due date when created, and `/calendar` shows a Monday-first month grid with each todo's title in its due-date cell.

**Architecture:** `dueDate` is a Payload `text` field holding a plain `YYYY-MM-DD` string (no time, no zone, so it cannot shift by a day), validated by one pure function shared by the field and the add form. A pure `src/lib/calendar.ts` builds the month grid and parses/shifts the `month` parameter. `/calendar` is a server component that reads todos and renders the grid for the requested month without deciding "today"; a small client component marks today and, when `month` is missing or invalid, navigates to the browser's current month. F1 patterns are kept: `TodoApp.tsx` posts to `/api/todos`; the `data-hydrated="true"` marker is used by e2e tests.

**Tech Stack:** Next.js (TypeScript), Payload CMS v3, SQLite, pnpm, Vitest (`tests/int/**/*.int.spec.ts`), Playwright (desktop and phone, Chromium and WebKit).

**Spec:** `specs/002-due-dates-calendar/spec.md` (Clarifications D11-D15 apply; `decisions.md` wins if present). App folder: `todo-cal/`. Run all commands from `todo-cal/` after `set -a; . ./.env; set +a`.

## Global Constraints

- `todos` gains optional `dueDate`: `text` field, `YYYY-MM-DD` only, stored as that exact string; migration in `todo-cal/src/migrations` applies cleanly to an empty database; `push` stays off. Existing todos keep `dueDate` null. (AC1, FR-001)
- A due date is valid only if it is a real calendar date (`2025-02-29` and `2026-02-30` invalid; `2028-02-29` valid). Invalid values are rejected by the server with nothing stored, and the form shows a visible message. (FR-011)
- Due date settable only at creation: field `access.update` returns false; no edit UI. (FR-012, D11)
- Add form: label `Due date`, `<input type="date">`, optional; empty submits a todo without `dueDate`. List shows `Due YYYY-MM-DD` (in a `<time dateTime>`) next to the title only when present. (FR-002, FR-003)
- `/calendar`: table of whole weeks, columns Monday..Sunday, leading/trailing adjacent-month days shown de-emphasized and holding their own todos. Within a cell: oldest first (`createdAt`, then `id` ascending). All titles shown, wrapped, cell grows; no truncation or "more" control, including at phone width. Completed titles struck through. (FR-004, FR-005, FR-015, D14)
- Month parameter `month=YYYY-MM`: year 1900-2100, month 01-12, exactly that format; anything else (missing, `abc`, `2026-13`, `1899-12`, `2101-01`, `2026-1`, repeated param) is invalid. Previous/next are links with accessible names `Previous month` / `Next month`; at 1900-01 previous and at 2100-12 next are not links (rendered disabled). (FR-006, FR-007, D15)
- The server never decides "today". After hydration the browser marks today's cell (visual class plus `aria-current="date"` plus visually hidden text `Today`) and, when `month` is missing or invalid, calls `router.replace('/calendar?month=YYYY-MM')` for the browser-local current month. (FR-008, FR-013, D12)
- `/calendar` has a `Today` button going to the browser-local current month; the list page has a link `Calendar`, the calendar page has a link `Todos` back to `/`. (FR-014, D13)
- Each cell's accessible text includes its full date, e.g. a visually hidden `5 December 2026`, so tests locate cells by role and name.
- Out of scope: week/day views, drag and drop, time of day, reminders, recurring todos, editing due dates, sign-in.
- Tests first; e2e tests use `page` locators by role or label, run at all four Playwright projects; never skip, `.only`, or weaken a test. Never commit `.env`, `*.db`, `.next`, `test-results`.
- No `pnpm install` / `pnpm add`; no network. Do not change `harness/`.

## Review Focus

1. Invalid or impossible due dates sent straight to the API (`2026-02-30`, `2025-02-29`, `2026-13-01`, `26-1-1`, `2026-12-05T10:00`, `"  "`) are rejected with nothing stored; empty string is treated as no date — Tasks 2, 3.
2. A due date never shifts by a day in far-east or far-west zones (`Pacific/Kiritimati`, `America/Los_Angeles`) in the list or on the calendar — Tasks 4, 5.
3. Odd `month` values (`2026-1`, `2026-12-01`, `2026-00`, ` 2026-12`, `month=a&month=b`, `1899-12`, `2101-01`) show the current month rather than an error page; prev/next stop at the 1900-01 and 2100-12 limits — Tasks 1, 5, 6.
4. A very long unbroken title or an HTML title like `<b>x</b>` inside a day cell wraps/shows as literal text and does not cause horizontal page scroll at phone width — Task 5.
5. Todos with no due date, due dates outside the shown month, and legacy rows with null `dueDate` never appear in the wrong cell; adjacent-month days in the grid show their own todos — Tasks 3, 5.

---

### Task 1: Month-grid and month-parameter logic (unit)

Serves AC3, AC4, AC6; FR-004, FR-007, FR-009, D15.

**Files:**
- Create: `todo-cal/src/lib/calendar.ts`
- Test: `todo-cal/tests/int/calendar.int.spec.ts`

**Interfaces:**
- Produces:
  - `export type YearMonth = { year: number; month: number }` (month 1-12)
  - `export type GridDay = { date: string; day: number; inMonth: boolean }` (`date` is `YYYY-MM-DD`)
  - `export const MIN_YEAR = 1900`, `export const MAX_YEAR = 2100`
  - `export function parseMonthParam(value: unknown): YearMonth | null` — null unless `value` is a string matching `^\d{4}-(0[1-9]|1[0-2])$` with year in 1900-2100.
  - `export function formatMonthParam(ym: YearMonth): string` → `'2026-12'`
  - `export function shiftMonth(ym: YearMonth, delta: -1 | 1): YearMonth | null` — null when the result leaves 1900-01..2100-12.
  - `export function monthGrid(ym: YearMonth): GridDay[][]` — pure; weeks of 7 days, Monday first, covering whole weeks from the Monday on/before the 1st to the Sunday on/after the last day. Uses `Date.UTC` arithmetic only (no local-time APIs).
  - `export function monthLabel(ym: YearMonth): string` → `'December 2026'` (English month names, fixed list, not `Intl`).

- [x] **Step 1: Write the failing test** `calendar.int.spec.ts`: `monthGrid({year:2026,month:2})` (2026-02-01 is a Sunday) has first row starting `2026-01-26`, six leading days from January with `inMonth:false`, first in-month day at index 6, 5 rows, last day `2026-03-01`; leap Feb `{2028,2}` contains `2028-02-29` with `inMonth:true` and `{2027,2}` does not contain `2027-02-29`; `{2026,12}` last row ends `2027-01-03` with trailing days `inMonth:false` (year change); `{2026,1}` first row starts `2025-12-29`; a month starting on Monday (`{2026,6}`) has no leading days; every week of every month 1900-01..2100-12 has length 7 and first day a Monday (loop, check via `new Date(date + 'T00:00:00Z').getUTCDay() === 1`); `parseMonthParam` returns `{year:2026,month:12}` for `'2026-12'` and `{1900,1}`, `{2100,12}`, and null for `'abc'`, `'2026-13'`, `'2026-00'`, `'1899-12'`, `'2101-01'`, `'2026-1'`, `'2026-12-01'`, `' 2026-12'`, `''`, `undefined`, `['2026-12']`, `42`; `shiftMonth({2026,12},1)` → `{2027,1}`; `shiftMonth({2026,1},-1)` → `{2025,12}`; `shiftMonth({1900,1},-1)` and `shiftMonth({2100,12},1)` → null; `formatMonthParam({2027,1})` → `'2027-01'`; `monthLabel({2026,12})` → `'December 2026'`.
- [x] **Step 2: Run** `pnpm test:unit` — Expected: FAIL (module not found).
- [x] **Step 3: Implement** the functions in `src/lib/calendar.ts` per the Interfaces block.
- [x] **Step 4: Run** `pnpm test:unit` — Expected: PASS.
- [x] **Step 5: Mark this task's boxes `- [x]` and commit** `git add todo-cal/src/lib todo-cal/tests/int && git commit -m "feat(calendar): month grid and month parameter logic"`

### Task 2: Shared due-date validation (unit)

Serves AC1, AC2; FR-011.

**Files:**
- Create: `todo-cal/src/lib/dueDate.ts`
- Test: `todo-cal/tests/int/dueDate.int.spec.ts`

**Interfaces:**
- Produces: `export type DueDateResult = { ok: true; value: string | null } | { ok: false; error: string }`; `export function validateDueDate(input: unknown): DueDateResult` — `undefined`, `null` and `''` → `{ ok: true, value: null }`; a string matching `^\d{4}-\d{2}-\d{2}$` that is a real calendar date (checked via `Date.UTC` round-trip) → `{ ok: true, value: input }`; everything else (other strings, whitespace-only, numbers, datetimes) → `{ ok: false, error: 'Due date must be a valid date.' }`.

- [x] **Step 1: Write the failing test** `dueDate.int.spec.ts`: `'2026-12-05'`, `'2028-02-29'`, `'1900-01-01'` ok with same value; `undefined`, `null`, `''` → `value: null`; `'2025-02-29'`, `'2026-02-30'`, `'2026-13-01'`, `'2026-00-10'`, `'26-1-1'`, `'2026-12-05T10:00'`, `'  '`, `'abc'`, `20261205`, `{}` → `{ ok: false, error: 'Due date must be a valid date.' }`.
- [x] **Step 2: Run** `pnpm test:unit` — Expected: FAIL (module not found).
- [x] **Step 3: Implement** `validateDueDate` in `src/lib/dueDate.ts` per Interfaces.
- [x] **Step 4: Run** `pnpm test:unit` — Expected: PASS.
- [x] **Step 5: Mark this task's boxes `- [x]` and commit** `git add todo-cal/src/lib todo-cal/tests/int && git commit -m "feat(todos): shared due-date validation"`

### Task 3: `dueDate` field and migration

Serves AC1; FR-001, FR-011, FR-012.

**Files:**
- Modify: `todo-cal/src/collections/Todos.ts` (add field), `todo-cal/src/migrations/index.ts` (generated), `todo-cal/src/payload-types.ts` (regenerated), `todo-cal/tests/helpers/seedTodos.ts` (item type gains `dueDate?: string`)
- Create: `todo-cal/src/migrations/<timestamp>_due_date.ts` and `.json` (generated), `todo-cal/tests/int/todosDueDate.int.spec.ts`

**Interfaces:**
- Consumes: `validateDueDate` from Task 2.
- Produces: `Todo.dueDate?: string | null` in `payload-types.ts`; `seedTodos([{ title, completed?, dueDate? }])`.

- [x] **Step 1: Write the failing test** `todosDueDate.int.spec.ts` (same setup as `todos.int.spec.ts`: clear `todos` in `beforeEach`, `overrideAccess: false`): create with `dueDate: '2026-12-05'` stores and returns exactly `'2026-12-05'`; create without it returns `dueDate` null/undefined and the todo works; create with `dueDate: ''` stores no date; each of `'2026-02-30'`, `'2025-02-29'`, `'2026-12-05T10:00'`, `'abc'` makes `create` reject and `find` returns 0 todos; an `update` with `data: { dueDate: '2027-01-01' }` on a todo created with `'2026-12-05'` leaves `'2026-12-05'`, and an update on a todo with no date leaves it empty; an update of `completed` still works on a dated todo.
- [x] **Step 2: Run** `pnpm test:unit` — Expected: FAIL (no `dueDate` field).
- [x] **Step 3: Add the field** to `Todos.ts`: `{ name: 'dueDate', type: 'text', access: { update: () => false }, validate }` where `validate` returns `true` or the error from `validateDueDate`; extend the existing `beforeValidate` hook so `''` becomes `null`. Update `seedTodos` type.
- [x] **Step 4: Create the migration:** run `pnpm payload migrate:create due_date`, normalize the generated file's indentation like the `todos` migration, confirm `index.ts` lists it, run `pnpm generate:types`. The migration adds nullable column `due_date` to `todos` (and its `down` removes it).
- [x] **Step 5: Verify against an empty database:** run `pnpm migrate` with a fresh `DATABASE_URL` pointing at a new file under `/tmp`, then `pnpm typecheck` and `pnpm test:unit` — Expected: migrate succeeds, typecheck clean, tests PASS.
- [x] **Step 6: Mark this task's boxes `- [x]` and commit** `git add todo-cal/src todo-cal/tests && git commit -m "feat(todos): optional dueDate field with migration"`

### Task 4: Due date in the add form and the list

Serves AC2; FR-002, FR-003, FR-011, FR-012.

**Files:**
- Modify: `todo-cal/src/app/(frontend)/TodoApp.tsx`, `todo-cal/src/app/(frontend)/styles.css`
- Create: `todo-cal/tests/e2e/todos-due-date.e2e.spec.ts`

**Interfaces:**
- Consumes: `validateDueDate` (Task 2); `Todo.dueDate` and `seedTodos` with `dueDate` (Task 3).
- Produces: form input labelled `Due date` (`id="todo-due-date"`); list item markup `<time dateTime="YYYY-MM-DD">Due YYYY-MM-DD</time>` after the title when `dueDate` is set.

- [x] **Step 1: Write the failing e2e test** `todos-due-date.e2e.spec.ts` (same `beforeEach` as `todos-list-add.e2e.spec.ts`: `resetTodos`, goto `/`, wait for `[data-hydrated="true"]`): (a) fill `Title` with `Pay rent`, `getByLabel('Due date').fill('2026-12-05')`, click `Add` → the first `listitem` shows `Pay rent` and text `Due 2026-12-05`, and the Due date input is cleared; (b) add `No date` with the date empty → its listitem has no text matching `/Due /`; (c) seeded legacy todo `{ title: 'Old' }` shows no `Due`; (d) with `test.use({ timezoneId: 'Pacific/Kiritimati' })` in one describe and `'America/Los_Angeles'` in another, add `Zone check` with `2026-12-05` and assert the item still reads `Due 2026-12-05` after `page.reload()`; (e) `page.route('**/api/todos', ...)` fulfilling POST with status 400 and body `{"errors":[{"data":{"errors":[{"path":"dueDate","message":"Due date must be a valid date."}]}}]}` → `getByRole('alert')` with text `Due date must be a valid date.` is visible, tied to the Due date input via `aria-describedby`, and no new listitem appears; (f) no listitem offers a control for editing the date (no `Due date` input inside any `listitem`).
- [x] **Step 2: Run** `pnpm build && pnpm test:e2e tests/e2e/todos-due-date.e2e.spec.ts` — Expected: FAIL (no Due date field).
- [x] **Step 3: Implement the form field:** state `dueDate`; `<label htmlFor="todo-due-date">Due date</label>` + `<input id="todo-due-date" type="date">`; on submit run `validateDueDate(dueDate)` and on failure set a `dueDateError` shown as `<p id="todo-due-date-error" role="alert">` with `aria-invalid`/`aria-describedby` on the input, without sending; include `dueDate` in the POST body only when non-empty; on a 400 response show the message whose `path === 'dueDate'` in `dueDateError` (title errors keep going to `titleError`); clear the date input after a confirmed add (same guard as title).
- [x] **Step 4: Implement the list display:** render the `<time>` element per Interfaces when `todo.dueDate` is a non-empty string; add minimal CSS so title and date wrap cleanly at phone width.
- [x] **Step 5: Run** `pnpm build && pnpm test:e2e tests/e2e/todos-due-date.e2e.spec.ts` and then `pnpm test:e2e` — Expected: PASS at all four projects, existing F1 e2e tests still PASS.
- [x] **Step 6: Mark this task's boxes `- [x]` and commit** `git add todo-cal/src todo-cal/tests && git commit -m "feat(todos): due date input and display"`

### Task 5: Calendar page with the month grid

Serves AC3, AC5; FR-004, FR-005, FR-008, FR-015, D14.

**Files:**
- Create: `todo-cal/src/app/(frontend)/calendar/page.tsx`, `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx` (client), `todo-cal/tests/e2e/calendar.e2e.spec.ts`
- Modify: `todo-cal/src/app/(frontend)/styles.css`

**Interfaces:**
- Consumes: `monthGrid`, `parseMonthParam`, `monthLabel`, `formatMonthParam`, `shiftMonth`, `GridDay`, `YearMonth` (Task 1); `seedTodos` with `dueDate` (Task 3).
- Produces:
  - `page.tsx`: `export default async function CalendarPage({ searchParams }: { searchParams: Promise<{ month?: string | string[] }> })`; calls `await connection()`; parses `month` with `parseMonthParam`; when valid, loads todos with `dueDate` within the grid's first..last date (`payload.find`, `overrideAccess: false`, `pagination: false`, `sort: ['createdAt', 'id']`), groups them into `Record<string, { id: number; title: string; completed: boolean }[]>` by `dueDate`, and renders `<CalendarView ym={...} weeks={...} todosByDate={...} />`; when invalid, renders `<CalendarView ym={null} />`.
  - `CalendarView` props: `{ ym: YearMonth | null; weeks?: GridDay[][]; todosByDate?: Record<string, { id: number; title: string; completed: boolean }[]> }`.
- Markup contract: `<h1>Calendar</h1>`; `<h2>` with `monthLabel`; `<table>` with `<th scope="col">` Mon, Tue, Wed, Thu, Fri, Sat, Sun; one `<td>` per `GridDay`, containing a visually hidden `D Month YYYY` (e.g. `5 December 2026`) plus the visible day number (`aria-hidden`), then a `<ul>` of titles, completed ones in `<s>`/class `done`; out-of-month cells carry class `outside`. Root wrapper sets `data-hydrated="true"` after mount. After mount, a `useEffect` computes today from the browser's local date and the matching cell gets class `today`, `aria-current="date"` and a visually hidden `Today`.

- [x] **Step 1: Write the failing e2e test** `calendar.e2e.spec.ts` (`resetTodos` in `beforeEach`; install `await page.clock.setFixedTime(new Date(2026, 11, 15, 12, 0, 0))` before `goto('/calendar?month=2026-12')`; wait for `[data-hydrated="true"]`): seed `{title:'Pay rent', dueDate:'2026-12-05'}`, `{title:'Done thing', dueDate:'2026-12-05', completed:true}`, `{title:'No date'}`, `{title:'Prev month day', dueDate:'2026-11-30'}` (shown in the leading cell), `{title:'Elsewhere', dueDate:'2027-03-01'}`; assert: heading `December 2026`; column headers in order Mon..Sun (`getByRole('columnheader')`); cell `getByRole('cell', { name: /5 December 2026/ })` contains `Pay rent` and `Done thing`, in that order, and `Done thing` has computed `text-decoration-line` containing `line-through` while `Pay rent` does not; `No date` and `Elsewhere` are absent from the page; cell `/30 November 2026/` contains `Prev month day`; the `/15 December 2026/` cell has `aria-current="date"` and text `Today`, and no other cell does; every row has 7 cells (`getByRole('row')` count is 1 header + 5 or the grid's weeks; cells count `% 7 === 0`); a day with 6 seeded todos (one 80-char unbroken `x` string, one `<b>bold</b>`) shows all six titles fully, `<b>bold</b>` as literal text, and `document.documentElement.scrollWidth <= window.innerWidth`; under `test.use({ timezoneId: 'Pacific/Kiritimati' })` and `'America/Los_Angeles'` the `5 December 2026` cell still holds `Pay rent`; `/calendar?month=2028-02` has a `29 February 2028` cell; `/calendar?month=2026-02` (Sunday start) first cell is `26 January 2026`.
- [x] **Step 2: Run** `pnpm build && pnpm test:e2e tests/e2e/calendar.e2e.spec.ts` — Expected: FAIL (404 on `/calendar`).
- [x] **Step 3: Implement** `page.tsx` and `CalendarView.tsx` per the Interfaces and Markup contract; for `ym === null` render only `<h1>Calendar</h1>` and `<p role="status">Loading the current month…</p>` (Task 6 adds the redirect). Add CSS: table-layout fixed, `overflow-wrap: anywhere` on titles, cells grow in height with no `overflow: hidden`, `.today` outline plus bold day number (not colour alone), `.outside` muted, `.done` line-through, a `.visually-hidden` utility.
- [x] **Step 4: Run** `pnpm build && pnpm test:e2e tests/e2e/calendar.e2e.spec.ts` — Expected: PASS at all four projects.
- [x] **Step 5: Mark this task's boxes `- [x]` and commit** `git add todo-cal/src todo-cal/tests && git commit -m "feat(calendar): month grid page"`

### Task 6: Month navigation, Today control, current-month redirect, links

Serves AC4; FR-006, FR-007, FR-013, FR-014, D12, D13.

**Files:**
- Modify: `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx`, `todo-cal/src/app/(frontend)/page.tsx` or `TodoApp.tsx` (add `Calendar` link), `todo-cal/src/app/(frontend)/styles.css`
- Create: `todo-cal/tests/e2e/calendar-nav.e2e.spec.ts`

**Interfaces:**
- Consumes: `CalendarView`, `shiftMonth`, `formatMonthParam`, `parseMonthParam` (Tasks 1, 5).
- Produces: in `CalendarView`, links `Previous month` / `Next month` (`next/link` to `/calendar?month=<formatMonthParam(shiftMonth(...))>`) rendered as `<span aria-disabled="true">` with the same text when `shiftMonth` returns null; a `Today` `<button type="button">` that does `router.push('/calendar?month=' + formatMonthParam(local current month))`; a `Todos` link to `/`; for `ym === null`, an effect that does `router.replace` to the browser-local current month; the home page shows a link `Calendar` to `/calendar`.

- [x] **Step 1: Write the failing e2e test** `calendar-nav.e2e.spec.ts` (fixed clock `new Date(2026, 11, 15, 12)`, `resetTodos`, seed `{title:'Pay rent', dueDate:'2026-12-05'}` and `{title:'New year', dueDate:'2027-01-10'}`): from `/calendar?month=2026-12` click link `Next month` → heading `January 2027`, `expect(page).toHaveURL(/month=2027-01$/)`, `New year` visible, `Pay rent` not; click `Previous month` twice → `November 2026`, URL `month=2026-11`; reload keeps `November 2026`; opening `/calendar?month=2026-12` directly shows `December 2026`; for each of `?month=abc`, `?month=2026-13`, `?month=1899-12`, `?month=2101-01`, `?month=2026-1`, `?month=a&month=b` and plain `/calendar`, the page ends at URL `month=2026-12` with heading `December 2026` and today's cell marked; `Today` button from `?month=2027-03` returns to `December 2026` with URL `month=2026-12`; `/calendar?month=1900-01` shows `Previous month` as not a link (`getByRole('link', { name: 'Previous month' })` count 0, text still visible) and `?month=2100-12` likewise for `Next month`, while the opposite control still works; on `/` click link `Calendar` → URL `/calendar...`; on the calendar click link `Todos` → URL `/`; the whole file also runs under `test.use({ timezoneId: 'Pacific/Kiritimati' })` with a fixed clock of `new Date('2026-12-31T20:00:00Z')` expecting `January 2027` as the current month (browser-local, not server).
- [x] **Step 2: Run** `pnpm build && pnpm test:e2e tests/e2e/calendar-nav.e2e.spec.ts` — Expected: FAIL (no navigation controls).
- [x] **Step 3: Implement** the controls, the `Today` button, the `ym === null` redirect effect and the two links per the Interfaces block; keep the `data-hydrated` marker.
- [x] **Step 4: Run** `pnpm build && pnpm test:e2e tests/e2e/calendar-nav.e2e.spec.ts` and then the full suite `pnpm typecheck && pnpm lint && pnpm test:unit && pnpm build && pnpm test:e2e` — Expected: all PASS at desktop and phone on Chromium and WebKit.
- [x] **Step 5: Mark this task's boxes `- [x]` and commit** `git add todo-cal/src todo-cal/tests && git commit -m "feat(calendar): month navigation, Today control, links"`
