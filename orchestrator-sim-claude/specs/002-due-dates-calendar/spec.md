# Feature Specification: Due dates and a month calendar view

**Feature Branch**: `claude/f2-calendar`

**Created**: 2026-11-29

**Status**: Draft

**Input**: GitHub issue #6 (tier: normal), "F2: Due dates and a month calendar view". Todos can have a due date, and a month calendar shows todos on their dates.

## Acceptance Criteria (verbatim from issue #6)

- **AC1**: The `todos` collection gains an optional `dueDate` field (date only, no time), with a migration. Existing todos keep working with no due date.
- **AC2**: When adding a todo, the user can optionally pick a due date; the list shows the due date next to the title.
- **AC3**: A calendar page at `/calendar` shows the current month as a grid of weeks (Monday first), with each todo's title in its due-date cell. Todos without a due date are not shown on the calendar.
- **AC4**: Previous / next month controls change the month shown; the URL reflects the month (e.g. `/calendar?month=2026-12`) so it can be reloaded or shared.
- **AC5**: Today's date cell is visually marked; completed todos are shown struck through on the calendar.
- **AC6**: Unit tests cover month-grid generation (month boundaries, leap February, a month starting on Sunday); Playwright tests cover AC2–AC4.

**Out of scope (from issue)**: Week/day views, drag and drop, time of day, time zones beyond the browser's local zone, reminders, recurring todos.

## Clarifications

### Session 2026-11-29

- Q: In the first and last week rows, how should cells for days in the previous or next month appear? → A: Show the day numbers dimmed, with no todos. Each todo appears only in its own month's grid, so it shows in exactly one cell (keeps the month-grid tests simple).
- Q: On a phone (375px), how should long titles or several todos in one calendar cell be handled? → A: Wrap the text, so the cell and its row grow taller; nothing is hidden or truncated. Note: F3 (#7) owns the phone calendar layout and may change this.
- Q: In which format should the home-page list show a todo's due date? → A: ISO `YYYY-MM-DD` (e.g. `2026-12-01`), inside a `<time datetime="YYYY-MM-DD">` element.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Give a todo a due date (Priority: P1): AC1, AC2

When adding a todo, the visitor can pick a due date as well as typing a title. The due date is optional. In the home-page list, a todo that has a due date shows that date next to its title. Todos without a due date, including every todo created before this feature, look and behave as before.

**Why this priority**: The calendar has nothing to show until todos can carry a due date.

**Independent Test**: Add one todo with a due date and one without; check that the list shows the date only for the first, and that both still exist after a reload.

**Acceptance Scenarios**:

1. **Given** the home page, **When** the visitor types "Pay rent", picks 2026-12-01 as the due date and submits, **Then** "Pay rent" appears in the list with `2026-12-01` shown next to its title. (AC2)
2. **Given** the home page, **When** the visitor types "Read book", leaves the due date empty and submits, **Then** "Read book" appears with no due date shown. (AC1, AC2)
3. **Given** a todo with a due date was added, **When** the visitor reloads the page, **Then** the same date (not shifted by a day) is still shown next to its title. (AC1, AC2)
4. **Given** todos that existed before this feature (no due date), **When** the migration has run and the visitor opens the home page, **Then** those todos are listed and can still be completed, un-completed and deleted. (AC1)
5. **Given** a todo was added with a due date, **When** the form is ready for the next entry, **Then** both the title and due date inputs are cleared. (AC2)

---

### User Story 2 - See this month's todos on a calendar (Priority: P1): AC3, AC5

The visitor opens `/calendar` and sees the current month laid out as weeks, Monday through Sunday. Each todo with a due date in that month appears by title in the cell for its due date. Today's cell is visibly highlighted. Completed todos are shown struck through.

**Why this priority**: This is the main new view the issue asks for.

**Independent Test**: Seed todos with due dates in the current month (one completed) and one without a due date. Open `/calendar` and check the grid, the placement of titles, the today marker and the strike-through.

**Acceptance Scenarios**:

1. **Given** today is in month M, **When** the visitor opens `/calendar` with no `month` parameter, **Then** month M is shown with its name and year, as a grid of week rows whose columns run Monday to Sunday. (AC3)
2. **Given** a todo "Dentist" due on the 14th of the shown month, **When** the calendar is shown, **Then** "Dentist" appears in the 14th's cell and in no other cell. (AC3)
3. **Given** a todo with no due date, **When** the calendar is shown, **Then** its title does not appear anywhere on the calendar. (AC3)
4. **Given** two todos due on the same day, **When** the calendar is shown, **Then** both titles appear in that day's cell. (AC3)
5. **Given** the current month is shown, **Then** today's cell is visually marked and the mark is also exposed to assistive technology (for example `aria-current="date"`), and no other cell is marked. (AC5)
6. **Given** a completed todo due in the shown month, **When** the calendar is shown, **Then** its title is struck through; a not-completed todo's title is not. (AC5)

---

### User Story 3 - Move between months with a shareable URL (Priority: P2): AC4

The visitor uses Previous and Next controls to move to the month before or after the one shown. The URL changes to name the shown month (for example `/calendar?month=2026-12`), so reloading the page or opening the URL elsewhere shows the same month.

**Why this priority**: Without it, todos due outside the current month can't be seen on the calendar.

**Independent Test**: Open `/calendar`, press Next, check the URL and grid, reload and check again, press Previous twice and check that the year changes when crossing January.

**Acceptance Scenarios**:

1. **Given** `/calendar?month=2026-11` is shown, **When** the visitor activates Next, **Then** December 2026 is shown and the URL is `/calendar?month=2026-12`. (AC4)
2. **Given** `/calendar?month=2026-12` is shown, **When** the visitor activates Next, **Then** January 2027 is shown and the URL is `/calendar?month=2027-01`. (AC4)
3. **Given** `/calendar?month=2027-01` is shown, **When** the visitor activates Previous, **Then** December 2026 is shown with URL `/calendar?month=2026-12`. (AC4)
4. **Given** a todo due 2026-12-25, **When** the visitor opens `/calendar?month=2026-12` directly (new tab or reload), **Then** December 2026 is shown with that todo in the 25th's cell. (AC3, AC4)
5. **Given** a shown month that is not the current month, **Then** no cell is marked as today. (AC5)

### Edge Cases

- **Invalid `month` parameter** (e.g. `2026-13`, `abc`, empty): the calendar falls back to the current month and does not error.
- **Month boundaries**: the first week row starts on the Monday on or before the 1st, and the last row ends on the Sunday on or after the last day. A month whose 1st is a Monday has no leading days from the previous month; a month starting on a Sunday (e.g. November 2026) has six leading days from the previous month.
- **Leap February**: February 2028 has 29 days, February 2027 has 28. A non-leap February that starts on a Monday (e.g. February 2027) fits in exactly 4 week rows.
- **Days from adjacent months** in the first and last rows: these cells show their day numbers dimmed and show no todos. A todo due on such a day appears only when its own month is shown, so each todo appears in exactly one cell of any grid.
- **Date-only correctness**: a due date picked as D is stored, listed and placed on the calendar as D in the browser's local zone, never shifted to D−1 or D+1 by time-zone conversion.
- **Many or long titles in one cell** at 375px width: the page must not scroll horizontally, and every title must stay readable. Long titles wrap and the cell (and its row) grows taller; titles are never truncated or hidden. F3 (#7) owns the phone calendar layout and may revise this.
- Titles on the calendar are shown as plain text, as on the list.
- A due date can be removed by leaving the date input empty; an empty value saves as "no due date", not an error.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001** (AC1): The todo record MUST gain an optional due date holding a calendar date only (year, month, day; no time of day). A migration MUST add it, and existing todos MUST stay valid with no due date.
- **FR-002** (AC1): The server MUST accept a missing or empty due date as "no due date" and MUST reject a due date that is not a real calendar date, so it is never saved.
- **FR-003** (AC2): The add-todo form MUST offer an optional due-date input, labelled for assistive technology, that can be used by keyboard and touch. Submitting with only a title still works as in F1.
- **FR-004** (AC2): The home-page list MUST show each todo's due date next to its title when it has one, formatted as ISO `YYYY-MM-DD` inside a `<time datetime="YYYY-MM-DD">` element, and show nothing extra when it does not.
- **FR-005** (AC3): A page at `/calendar` MUST show one month as a grid of week rows with columns Monday to Sunday, column headers for the weekdays, and a heading with the month name and year.
- **FR-006** (AC3): Each todo whose due date falls in the shown month MUST appear by title in that date's cell. Todos without a due date MUST NOT appear on the calendar. Cells for days of the previous or next month MUST show their day number visually dimmed and MUST NOT show any todos. In a cell, long or multiple titles MUST wrap (the row grows taller) rather than be truncated.
- **FR-007** (AC4): The page MUST provide Previous and Next month controls. Activating one MUST show the adjacent month (crossing year boundaries correctly) and update the URL query to `month=YYYY-MM`.
- **FR-008** (AC4): Opening `/calendar?month=YYYY-MM` directly MUST show that month. With no parameter, or an invalid one, the current month in the browser's local zone MUST be shown.
- **FR-009** (AC5): When the shown month contains today's date (browser local zone), that cell MUST be visually distinct and marked for assistive technology. No other cell may be marked.
- **FR-010** (AC5): Completed todos MUST be shown struck through on the calendar.
- **FR-011** (AC6): Month-grid generation (which dates make up each week row for a given month) MUST be a self-contained rule that can be unit tested on its own. Unit tests MUST cover month boundaries (first and last rows, year rollover), a leap February, and a month starting on a Sunday.
- **FR-012** (AC6): Playwright tests MUST cover AC2, AC3 and AC4 on the desktop and phone projects, each named after the AC it proves.
- **FR-013** (Constitution VI): The calendar and the updated list MUST work from 375px to desktop width without horizontal scrolling. The Previous and Next controls and the due-date input MUST be touch targets of at least 44px.
- **FR-014**: The home page and the calendar page MUST link to each other so the calendar can be reached without typing the URL.
- **FR-015** (Constitution V): The todos collection keeps its explicit, open access rules from F1. The new field adds no new access path.

### Key Entities

- **Todo** (extended from F1): `title`, `completed` and creation time are unchanged. New: `dueDate`, an optional calendar date with no time of day. Absent for existing todos.
- **Calendar month** (derived, not stored): a year and month, written `YYYY-MM` in the URL. It expands into a list of week rows. Each row has 7 days, Monday to Sunday, and each day is either in the shown month or in an adjacent one.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A visitor can add a todo with a due date in one form submission and see that date in the list without a page reload.
- **SC-002**: 100% of todos with a due date in the shown month appear in exactly the right cell. 0 todos without a due date appear on the calendar.
- **SC-003**: Reloading or sharing any `/calendar?month=YYYY-MM` URL shows the same month 100% of the time.
- **SC-004**: Due dates never shift by a day between being picked, being listed and being shown on the calendar, in any browser local zone.
- **SC-005**: All AC2–AC4 journeys pass at both phone (375px) and desktop sizes, with no horizontal scrolling.

## Assumptions

- "Today" and "current month" are worked out in the browser's local zone (the issue rules out other time zones). The server-rendered page and the browser must agree on them, or the browser's value wins.
- The due date is shown in the list as ISO `YYYY-MM-DD` in a `<time datetime>` element (see Clarifications), independent of browser locale.
- Editing the due date of an existing todo is not required by the issue and is out of scope. A due date is set only when the todo is added.
- The calendar is read-only: no adding, completing or deleting todos from calendar cells (drag and drop is out of scope).
- Overdue todos get no special highlight. Only today's cell is marked.
- The list order (newest first, from F1) stays the same. Due dates do not re-sort the list.
- There is still no sign-in (F4). All visitors share one list, so the calendar shows every todo.
- Out of scope: week/day views, drag and drop, time of day, time zones beyond the browser's local zone, reminders, recurring todos, sharing, deployment.
