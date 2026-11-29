# Contract: Calendar page UI (`/calendar`) — F3 delta

Extends [F2's contract](../../002-due-dates-calendar/contracts/calendar-page-ui.md). Everything there still holds except where noted ("supersedes"). "Phone size" = viewport width < 600px (`@media (max-width: 599px)`); "desktop size" = ≥ 600px.

## URL

- `/calendar?month=YYYY-MM&day=YYYY-MM-DD` selects that day and shows the day panel.
- `day` is honoured only if it is a real date (`isRealIsoDate`) in the **shown** month; otherwise (invalid, other month, empty, array → first value checked) no panel, no selected marker, HTTP 200, no error.
- Previous/Next `href`s remain exactly `/calendar?month=<YYYY-MM>` (no `day=`).
- The F2 "Link to list" row is replaced by the shared header ([shared-header-ui.md](./shared-header-ui.md)).

## Elements (new or changed)

| Element | Role / locator | Name / text / attributes |
|---|---|---|
| Day link (in-month cells only) | `link` inside `td[data-date]`, class `calendar-day-link` | `aria-label` = `<D> <Month> <YYYY>` (e.g. `14 November 2026`), followed by `, 1 todo` / `, N todos` when the day has todos; `href="/calendar?month=<shown>&day=<date>"`; fills the cell; ≥ 44×44px at 375px |
| Outside-month cell | `td[data-outside]` | **no link** (unchanged F2 content) |
| Day number | first text of the cell (inside the link) | unchanged |
| Count badge | `td[data-date] .calendar-count`, `aria-hidden="true"` | number of todos due that day, e.g. `3`; present only when ≥ 1; **visible at phone size only** (`display: none` at desktop) |
| Titles in a cell | F2 `listitem`s in the cell's `list` (inside the link) | unchanged DOM; visible at desktop; **visually hidden (clip) at phone size** but kept in the accessibility tree — supersedes F2 "nothing truncated or hidden" at phone size |
| Selected day | the day link with `aria-current="true"`; its `td` has class `is-selected` and a visible outline distinct from today | at most one; none when no valid `day` |
| Day panel | `region` (`section.day-panel`) after the table, named by its heading | heading level **3**: `Todos on <D> <Month> <YYYY>` |
| Panel item | `listitem` in the panel's `list` | full title as plain text, same order as the cell (dueDate, createdAt, id); wraps (`overflow-wrap: anywhere`) |
| Completed panel item | same with `data-completed` | `text-decoration-line: line-through`; visually hidden ` (completed)` suffix |
| Empty panel | text in the panel | `No todos on this day.` |

Unchanged and relied on by F2 tests: only one `heading` level 2 (the month), only one `[aria-current="date"]` (today's `td`), the `table` named by the month heading, `td[data-date]`/`data-outside`.

## Behaviour

- Activating a day link (click, tap, Enter) navigates with Next `Link` (`scroll={false}`); the page re-renders server-side with fresh todos; the panel is then scrolled into view (`block: 'nearest'`).
- Works identically at desktop and phone sizes; only the cell presentation (titles vs count) differs.
- Read-only: no complete/delete on this page.

## Layout

- No horizontal scroll at 375px with: 3 todos on one day (one a 200-char unbroken title), a 6-row month (November 2026), and the day panel open.
- Desktop: cells show titles exactly as in F2.
