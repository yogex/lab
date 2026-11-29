# Contract: Calendar page UI (`/calendar`)

Accessible hooks the Playwright tests rely on. Builders must keep these names, roles and attributes stable.

## URL
- `/calendar?month=YYYY-MM` shows that month (`01`–`12`).
- `/calendar` or an invalid `month` (`2026-13`, `abc`, ``, `2026-1`) shows the current month in the browser's local zone; HTTP 200, no error, URL unchanged.

## Elements

| Element | Role / locator | Accessible name / text |
|---|---|---|
| Page heading | `heading` level 1 | `Calendar` |
| Month heading | `heading` level 2 | `<Month name> <year>`, English, e.g. `December 2026` |
| Previous control | `link` | `Previous month`; `href="/calendar?month=<previous YYYY-MM>"`; ≥ 44×44px |
| Next control | `link` | `Next month`; `href="/calendar?month=<next YYYY-MM>"`; ≥ 44×44px |
| Link to list | `link` | `Todos` → `/` |
| Grid | `table`, named by the month heading (`aria-labelledby`) | — |
| Weekday headers | `columnheader` × 7 in order | `Mon`, `Tue`, `Wed`, `Thu`, `Fri`, `Sat`, `Sun` |
| Week rows | `row` inside `tbody` | one per week (4–6) |
| Day cell | `cell` with `data-date="YYYY-MM-DD"` | first text is the day number (`1`–`31`) |
| Adjacent-month cell | same, plus `data-outside` | day number dimmed (reduced opacity/colour), contains no todo titles |
| Today cell | the in-month cell for the browser's local date | `aria-current="date"` and visible highlight; at most one per page; none when the shown month isn't the current month |
| Todo in a cell | `listitem` in the cell's `list` | the todo's title as plain text |
| Completed todo | same `listitem` with `data-completed` | `text-decoration-line: line-through`; visually hidden ` (completed)` suffix |
| Loading placeholder | text | `Loading calendar…`, only while the browser works out the current month (no/invalid `month`) |

## Layout
- `table-layout: fixed`, full width; no horizontal scroll from 375px to desktop (`document.documentElement.scrollWidth <= clientWidth`).
- Titles wrap (`overflow-wrap: anywhere`); cells/rows grow taller; nothing truncated or hidden.

## Behaviour
- Read-only: no add/complete/delete on this page.
- Next/Previous navigate (full Next.js navigation) and cross year boundaries: `2026-12` → Next → `2027-01`; `2027-01` → Previous → `2026-12`.
- A todo appears only in the cell of its `dueDate` when that date is in the shown month; never in adjacent-month cells; todos without a due date never appear.
