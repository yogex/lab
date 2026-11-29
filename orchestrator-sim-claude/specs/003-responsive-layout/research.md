# Research: Responsive layout and desktop/phone journeys (F3)

Phase 0 output for [plan.md](./plan.md). The tech stack is fixed (constitution, AGENTS.md); no NEEDS CLARIFICATION remained after `/speckit-clarify`. Each entry records a design decision.

## R1. Where the shared header lives

- **Decision**: A `SiteHeader` client component (`src/app/(frontend)/SiteHeader.tsx`) rendered once by `src/app/(frontend)/layout.tsx` above `{children}`. It uses `usePathname()` to set `aria-current="page"` on the current link. The per-page `<nav className="app-nav">` blocks in `page.tsx` and `calendar/page.tsx` are removed.
- **Rationale**: The route-group layout wraps every frontend page (including all `?month=`/`?day=` variants) and is the single source of navigation (FR-001). `usePathname` works during SSR in client components, so `aria-current` is in the server HTML and hydration matches. The `(payload)` admin has its own root layout and is unaffected.
- **Alternatives**: Importing a header in each page (duplication, easy to miss a page); server component reading headers for the path (Next has no supported pathname API in layouts).

## R2. Header markup and names

- **Decision**: `<header class="site-header">` (role `banner`) with a non-heading app name `<span class="site-name">Todo + Calendar</span>` and `<nav aria-label="Main">` holding links `Todos` → `/` and `Calendar` → `/calendar`. Current-page rule: `Todos` is current when pathname is `/`; `Calendar` when pathname is `/calendar` or starts with `/calendar/`. The rule is a pure `isCurrentPath(pathname, href)` in `src/lib/nav.ts` (unit-tested).
- **Rationale**: The app name must not be an `<h1>` — existing tests assert the page `<h1>` texts ("Todo + Calendar", "Calendar"), and a second `h1` would break strict-mode locators. Link names stay exactly `Todos` / `Calendar`, so the existing F1/F2 navigation tests (`getByRole('link', { name, exact: true })`) keep passing unchanged.
- **Alternatives**: Hamburger menu (spec: both links visible, no hidden menu).

## R3. Phone/desktop breakpoint

- **Decision**: One CSS breakpoint, `@media (max-width: 599px)` = "phone size". Both phone projects (Pixel 7 = 412px, iPhone 13 = 390px) and the explicit 375px checks fall under it; Desktop Chrome (1280px) does not. The existing `max-width: 480px` rules are merged into it.
- **Rationale**: Titles cannot be read in ~51px columns (375 − 16px padding) / 7; at 600px+ columns are ≥ 80px and titles wrap acceptably as in F2. Plain CSS, no JS width detection, so server HTML and client agree (no hydration risk).
- **Alternatives**: `matchMedia` in JS (hydration mismatch risk, more code); a breakpoint below 412px (the `phone` project would then show titles, contradicting the spec's "phone size is the phone project's viewport").

## R4. Calendar cell: count at phone size, titles at desktop

- **Decision**: Each in-month cell always renders the same DOM: a day link containing the day number, a count badge `<span class="calendar-count" aria-hidden="true">N</span>` (only when N > 0), and the F2 title list `<ul class="calendar-todos">`. CSS switches presentation: desktop hides the count (`display: none`) and shows titles; phone shows the count and visually hides the title list (the existing `.visually-hidden` clip pattern, applied with a media query), so the titles stay in the DOM and accessibility tree.
- **Rationale**: Presentation-only change via CSS (constitution VI). The cell's semantic content (which todos are due, which are completed) is identical at every size, so the F2 role-based assertions (`listitem` text, order, `data-completed`, `line-through`, plain text) remain valid in the `phone` project unchanged. Visually, the phone cell shows only the count (FR-005).
- **Alternatives**: `display: none` titles at phone (removes them from the a11y tree and breaks ~8 F2 tests in the `phone` project, which would then need rewriting); truncated titles (rejected in clarification).

## R5. Day selection as plain links

- **Decision**: In-month cells contain one `<a>` (Next `Link`, `scroll={false}`) that fills the cell: `href="/calendar?month=YYYY-MM&day=YYYY-MM-DD"`, `aria-label="<D> <Month> <YYYY>"` plus `", N todo(s)"` when N > 0 (e.g. `14 November 2026, 3 todos`, `14 November 2026, 1 todo`). The selected day's link gets `aria-current="true"` and its `<td>` gets class `is-selected`. Outside-month cells get no link. Prev/Next hrefs stay `?month=` only.
- **Rationale**: FR-006 requires plain, shareable, keyboard-operable links. `aria-current="true"` (not `"date"`) keeps F2's "exactly one `[aria-current="date"]`" test true, and the link is a different element from the today `<td>`. A block link filling the cell makes the whole cell the touch target (≥ 44×44 at 375px: column ≈ 51px, `min-height: 44px`). `<ul>` inside `<a>` is valid HTML (transparent content, no interactive descendants).
- **Alternatives**: `<button>` + client state (not shareable, spec wants URL); stretched-link `::after` overlay (the measured link box would be smaller than the target).

## R6. Selected-day validation

- **Decision**: `calendar/page.tsx` reads `day` like `month` (first value if array) and passes it raw. `CalendarView` resolves `selected = parseSelectedDay(day, shown)` — a pure helper in `src/lib/monthGrid.ts` returning the ISO string only if `isRealIsoDate(day)` and `monthOf(day)` equals the shown month, else `null`. `null` → no panel, no error.
- **Rationale**: The shown month may depend on the browser's "today" (no `month=`), so validation happens on the client after `shown` is known; pure function is unit-testable (edge cases: `2026-02-30`, `abc`, other month, empty).
- **Alternatives**: Server-side validation only (cannot know the shown month when `month=` is absent).

## R7. Day panel

- **Decision**: Rendered by `CalendarView` below the table when `selected` is set: `<section class="day-panel" aria-labelledby="day-panel-heading">` with `<h3 id="day-panel-heading">Todos on <D> <Month> <YYYY></h3>`, then either `<ul class="day-panel-list">` of `<li>` (full title; completed → `data-completed`, `line-through`, visually hidden ` (completed)`) in the same order as the cell, or `<p class="day-panel-empty">No todos on this day.</p>`. After the selected day changes, `useEffect` calls `panel.scrollIntoView({ block: 'nearest' })`.
- **Rationale**: `h3` because F2 tests locate the month heading with `getByRole('heading', { level: 2 })` (strict mode; a second `h2` would break them). Panel is outside the table, so F2's `grid(page).getByRole('listitem')` counts are unaffected. `scroll={false}` + `scrollIntoView` keeps the grid in place and brings the panel into view on phones.
- **Alternatives**: Modal/dialog (needs focus trapping, more JS); filtering the home list (leaves the calendar).

## R8. Day label format

- **Decision**: Pure `dayLabel(iso)` → `"14 November 2026"` (no leading zero, English month from the existing `MONTH_NAMES`), and `dayHref(shown, iso)` → `/calendar?month=2026-11&day=2026-11-14`, both in `src/lib/monthGrid.ts`; parsed from the string, never via a local-zone `Date` (F2 R1).
- **Rationale**: Locale- and zone-independent, consistent with `monthLabel`.

## R9. Touch targets (44×44)

- **Decision**: Existing rules already give 44px to `.todo-check` (label around the checkbox), `.todo-delete`, `.todo-add`, `.calendar-nav`. Add: header links `min-width/min-height: 44px` with padding; `.calendar-day-link` `display: flex; flex-direction: column; min-height: 44px; width: 100%`. Tests measure `boundingBox()` of: the checkbox's wrapping `label.todo-check`, the Delete button, the Add button, Previous/Next links, both header links, and every in-month day link.
- **Rationale**: Spec allows the checkbox to meet the size via its clickable label (US2 scenario 5).

## R10. Horizontal overflow at 375px

- **Decision**: Keep `table-layout: fixed`, `overflow-wrap: anywhere` on titles (list, cell titles at desktop, panel), `min-width: 0` on flex children, header `flex-wrap: wrap`. Tests assert `document.documentElement.scrollWidth <= clientWidth` after `page.setViewportSize({ width: 375, height: 812 })`, on `/` (200-char unbroken title, dated) and `/calendar` (3 todos on one day incl. the 200-char one, November 2026 = 6 rows, day panel open).
- **Rationale**: AC2/AC5 at exactly 375px, independent of the phone project's real width (spec Assumptions).

## R11. Test organisation and determinism

- **Decision**: New `tests/e2e/layout.spec.ts` (describe `F3 ...`; AC1, AC2, AC3, AC5) and `tests/e2e/journey.spec.ts` (AC4 a/b/c). Both run in `desktop`, `phone` and CI `phone-webkit` (no project filtering). `beforeEach` → `clearTodos`. Clock fixed with `page.clock.setFixedTime(new Date(2026, 10, 14, 12))` (local) before navigation, as in F2; the journey enters due date `2026-11-14` in the date input and moves between pages only via header links. Phone/desktop expectations for the cell (count vs title) branch on the viewport width (`page.viewportSize().width < 600`).
- **Unit**: `tests/unit/nav.test.ts` (AC1: `isCurrentPath`), `tests/unit/dayPanel.test.ts` (AC2: `parseSelectedDay`, `dayLabel`, `dayHref`).
- **Rationale**: Constitution I/II: every test title starts with its F3 `ACn:`; F2's test files keep F2 numbering. Fixed clock prevents month-boundary flakiness.

## R12. The one F2 test that contradicts F3

- **Decision**: `calendar.spec.ts` › `AC3: a long title wraps inside its cell with no horizontal scroll and is fully visible` asserts that at 375px (and, in the `phone` project, at its own width) the 200-char title is visible and fits **inside the cell**. F3 AC2 (clarified) replaces exactly that behaviour with a count at phone size. The test is updated, not weakened: at desktop width it keeps every existing assertion unchanged; at phone width (< 600px) it asserts no horizontal scroll, the cell shows count `1`, and — after selecting the day — the full title is visible in the day panel with `scrollWidth <= clientWidth`, `scrollHeight <= clientHeight` and its box inside the panel. The F2 contract line "nothing truncated or hidden" is superseded at phone size by [contracts/calendar-page-ui.md](./contracts/calendar-page-ui.md).
- **Rationale**: FR-008 freezes F1/F2 tests "at desktop size"; this test's phone-size half asserts behaviour AC2 explicitly changes. Same guarantee (no scroll, full title readable at 375px), moved to where the title now lives. All other F1/F2 tests stay unchanged (R2, R4, R5, R7 are designed so they keep passing).
- **Alternatives**: Leave the test and keep titles in phone cells (violates AC2 clarification); delete the test (forbidden).
