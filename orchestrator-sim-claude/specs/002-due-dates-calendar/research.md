# Research: Due dates and a month calendar view

**Feature**: `specs/002-due-dates-calendar/spec.md` (issue #6) | **Date**: 2026-11-29

The tech stack is fixed (constitution III/VI, AGENTS.md). There were no open NEEDS CLARIFICATION items in the Technical Context. The research below records the design decisions that the spec leaves open.

## R1. How to store a date-only `dueDate` in Payload

- **Decision**: A Payload `text` field named `dueDate`, not required, holding a strict ISO calendar date `YYYY-MM-DD` (SQLite column `due_date text`, nullable). A field `beforeValidate` hook turns `''`, `undefined` and whitespace into `null`. A field `validate` calls a pure `validateDueDate()` from `src/lib/dueDate.ts` that accepts `null` or a real calendar date and rejects anything else (`2026-02-30`, `2026-13-01`, `12/01/2026`, `2026-1-5`) with the message `Due date must be a valid date (YYYY-MM-DD)`. Admin shows it with `admin.description: 'YYYY-MM-DD'`.
- **Rationale**: Payload's `date` field always stores a full ISO timestamp (`2026-12-01T00:00:00.000Z`) and its admin date picker converts through the browser's zone. Reading that back with `new Date()` in a zone west of UTC gives the previous day, which breaks SC-004. A `YYYY-MM-DD` string has no time and no zone, so the value picked is the value stored, listed and placed — byte for byte. The browser's `<input type="date">` already produces and accepts exactly this format. Lexical order of `YYYY-MM-DD` equals date order, so range queries (`greater_than_equal` / `less_than_equal`) work on the text column if ever needed.
- **Alternatives considered**:
  - Payload `date` field with `pickerAppearance: 'dayOnly'` and a hook normalising to midnight UTC: still a timestamp in storage and API; every reader has to remember to slice/format in UTC. Easy to get wrong in one place.
  - Three integer fields (year/month/day): awkward API, no gain.

## R2. Where "today" and "current month" are worked out

- **Decision**: In the browser. The `/calendar` server component reads the `month` query param and the dated todos, and passes the raw param string plus the todos to a client component `CalendarView`. The client:
  - computes `today` (`YYYY-MM-DD` from local `getFullYear/getMonth/getDate`) after mount (`useEffect` → state), so server HTML and first client render match (no hydration mismatch);
  - if `month` is a valid `YYYY-MM`, renders that month's grid immediately (server-rendered), adding the today marker once `today` is known;
  - if `month` is missing or invalid, renders a short "Loading calendar…" placeholder until `today` is known, then shows the current local month. The URL is left as is (no redirect); Previous/Next links then carry an explicit `month`.
- **Rationale**: The spec says the browser's local zone wins (Assumptions). The server runs in the container's zone (UTC) and cannot know it. Doing it on the client is the only way to be correct at month edges (e.g. 23:30 on 30 Nov in UTC−5 is already 1 Dec in UTC).
- **Alternatives considered**: Cookie/header carrying the zone (extra moving part, first visit still wrong); client-side redirect to `?month=` (adds a history entry and a flash; not required by AC4).

## R3. Month-grid generation

- **Decision**: Pure module `src/lib/monthGrid.ts`, no React, no Payload, no dependency on the process time zone:
  - `parseMonth(param: unknown): { year: number; month: number } | null` — accepts only `^\d{4}-(0[1-9]|1[0-2])$`, year 1–9999.
  - `formatMonth({year, month}): 'YYYY-MM'`, `addMonths(ym, delta)` (year rollover).
  - `monthOf(isoDate)` / `toIsoDate(year, month, day)` helpers.
  - `buildMonthGrid({year, month}): CalendarDay[][]` — array of weeks, each exactly 7 `{ date: 'YYYY-MM-DD', day: number, inMonth: boolean }`, Monday first. Leading days = `(weekdayOfFirst + 6) % 7` (Mon=0 … Sun=6), trailing days fill to the Sunday on or after the last day. Rows: 4–6.
  - `monthLabel({year, month})` → `December 2026` (fixed English month names, so it is locale-independent and testable).
  - All arithmetic uses `Date.UTC(...)` and `getUTC*`, so the result is the same in every zone.
- **Rationale**: FR-011 requires the rule be unit testable on its own. UTC arithmetic on calendar dates avoids DST bugs (a local-midnight `Date` + 24h can skip or repeat a day).
- **Alternatives considered**: A date library (date-fns/dayjs) — not needed for ~60 lines; constitution prefers simple.

## R4. Getting todos to the calendar

- **Decision**: The `/calendar` page (server component, `dynamic = 'force-dynamic'`) loads every todo with a due date via the Local API: `where: { dueDate: { exists: true } }`, `limit: 0`, `pagination: false`, `sort: ['dueDate', 'createdAt', 'id']`, `select: { title: true, completed: true, dueDate: true }`. It passes them to `CalendarView`, which groups them by `dueDate` into a `Map` and shows only those whose date is an in-month cell of the shown grid.
- **Rationale**: Scale is one small shared list (F1). Loading all dated todos lets the client decide the month (R2) without a second request. Sorting gives a stable order inside a cell (oldest-added first).
- **Alternatives considered**: Server-side range query per month — needs the month on the server, which fails for the no-param case (R2). Client REST fetch — extra loading state and request for no gain.

## R5. Month navigation and URL

- **Decision**: Previous / Next are Next.js `<Link>`s to `/calendar?month=<YYYY-MM>` computed with `addMonths`. Navigation re-renders the dynamic server page with the new param. Both links have accessible names `Previous month` / `Next month` and visible text (`‹ Prev`, `Next ›` are fine as long as the accessible name is exact). Each is ≥44×44px.
- **Rationale**: Links give real, shareable URLs, work without JS and with keyboard, and keep browser history sensible. AC4 needs only the URL to reflect the month.
- **Alternatives considered**: Client state + `history.pushState` — duplicates the router, reload path still needs server support.

## R6. Calendar markup and accessibility

- **Decision**: A `<table>` with `<caption>`-less heading `<h2 id="calendar-heading">December 2026</h2>`, `aria-labelledby` on the table, `<thead>` with seven `<th scope="col">` (`Mon` … `Sun`, with `abbr`/`title` for full names), one `<tr>` per week, one `<td>` per day carrying `data-date="YYYY-MM-DD"`. In-month cells: day number + `<ul>` of titles (`<li>`; completed ones get `data-completed` and `text-decoration: line-through`, plus visually hidden text ` (completed)`). Adjacent-month cells: `data-outside`, dimmed day number, no list. Today's cell: `aria-current="date"` and a `.is-today` style (outline + bold number). Layout: `table-layout: fixed; width: 100%`, `overflow-wrap: anywhere` on titles so long titles wrap and rows grow (no truncation, no horizontal scroll at 375px).
- **Rationale**: A table is the semantic structure for a week × weekday grid and gives tests stable locators (`getByRole('table')`, `td[data-date=…]`). Fixed layout keeps 7 columns inside 375px (≈ 50px each).
- **Alternatives considered**: CSS grid of `div`s with `role="grid"` — needs manual ARIA and keyboard handling that the read-only view doesn't need.

## R7. Due-date input on the add form

- **Decision**: `<input type="date" id="new-todo-due" aria-label`/`<label>` "Due date (optional)", in the existing add form, `min-height: 44px`. Sent as `dueDate: value || null` in the POST body. Cleared with the title on success (scenario 1.5). Client runs `validateDueDate` before sending (defensive — browsers only produce valid values or `''`). Server 400 messages for `dueDate` are shown through the existing `firstFieldMessage` alert path.
- **Rationale**: Native date input is accessible, keyboard and touch friendly on every target browser, and emits `YYYY-MM-DD` in all locales. No dependency.
- **E2E note**: Playwright `locator.fill('2026-12-01')` works on `type="date"` in Chromium and WebKit.

## R8. Showing the due date in the list

- **Decision**: In each `<li>`, after the title: `<time className="todo-due" dateTime={dueDate}>{dueDate}</time>` only when `dueDate` is set. Accessible text stays the same as the visible ISO string (spec clarification). Optionally prefixed with a visually hidden "due " for screen readers.
- **Rationale**: Directly from the spec clarification; no parsing so no shift (SC-004).

## R9. Migration

- **Decision**: After adding the field, run `pnpm payload migrate:create due_date`. Expected generated SQL: `ALTER TABLE \`todos\` ADD \`due_date\` text;` (down: drop column via table rebuild, as Payload generates). Regenerate `src/payload-types.ts` (`dueDate?: string | null`). Import map unchanged.
- **Rationale**: Constitution III; nullable column keeps existing rows valid (AC1). An e2e/API check proves a todo created without `dueDate` still completes/deletes.

## R10. Testing approach

- **Unit (Vitest)**: `tests/unit/monthGrid.test.ts` (AC6: Nov 2026 starts Sunday → 6 leading days; Feb 2027 starts Monday → exactly 4 rows, 0 leading/trailing; Feb 2028 leap → 29 in-month days; Feb 2026/2100 non-leap; Dec 2026 → Jan 2027 trailing days and `addMonths` year rollover both ways; every row 7 days Mon–Sun; in-month count equals days in month; `parseMonth` rejects `2026-13`, `abc`, `''`, `2026-1`). `tests/unit/dueDate.test.ts` (AC1: null/empty accepted, `2026-02-29` rejected, `2028-02-29` accepted, wrong formats rejected).
- **E2E (Playwright, desktop + phone)**: `tests/e2e/calendar.spec.ts` and additions to `todos.spec.ts`. Deterministic "today" via `page.clock.setFixedTime(new Date(2026, 10, 14, 10, 0))` (local zone) before `page.goto`. Seed via REST with `createTodo(request, title, { dueDate, completed })` (extend helper). Cases: AC2 add with/without date + reload + inputs cleared; AC1 API rejects `2026-02-30` with 400 and accepts `null`; AC3 grid Monday-first headers, placement in exactly one cell, undated todo absent, two todos same cell; AC4 Next/Previous across the year with URL checks, direct load of `?month=2026-12`, invalid param fallback; AC5 today marked with `aria-current="date"` only in the current month, completed struck through; 375px no horizontal scroll (`scrollWidth <= clientWidth`) and ≥44px controls; links between pages. A date-shift check runs with `test.use({ timezoneId: 'America/Los_Angeles' })` and one with `'Pacific/Kiritimati'` (UTC+14) on a single test to cover SC-004.
