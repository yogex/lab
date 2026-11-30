# Feature Specification: Due dates and a month calendar view

**Feature Branch**: `n/a` (no branch created; issue #39)

**Created**: 2026-11-30

**Status**: Draft

**Input**: User description: "F2 (issue #39, tier normal): Todos can have a due date, and a month calendar shows todos on their dates."

## Clarifications

### Session 2026-11-30

- Q: Can a due date be added, changed or cleared on an existing todo (FR-012)? → A: Creation only, no edit UI (D11).
- Q: How is "today" determined when /calendar is rendered on the server? → A: The server renders the grid; the browser marks today and picks the default month after hydration (D12).
- Q: How does a user reach /calendar, and get back to the current month? → A: Links between list and calendar, plus a "Today" control (D13).
- Q: How are many or long titles shown in a day cell? → A: All titles shown, wrapped; the cell grows (D14).
- Q: What range of months is valid for the month parameter? → A: Years 1900-2100; outside falls back to the current month (D15).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Add a todo with a due date (Priority: P1)

When adding a todo, a visitor can optionally pick a due date (a calendar day, no time). The list shows the due date next to the title. Todos added without a date, and todos that existed before this feature, keep working and show no date.

**Why this priority**: Without due dates there is nothing to put on the calendar.

**Independent Test**: Add one todo with a date and one without; check the list shows the date only for the first. Check older todos still display.

**Acceptance Scenarios**:

1. **Given** the add form, **When** the visitor enters a title and picks a due date and submits, **Then** the todo appears in the list with its due date next to the title.
2. **Given** the add form, **When** the visitor enters a title and leaves the date empty, **Then** the todo is added with no due date shown.
3. **Given** todos created before this feature, **When** the visitor opens the list, **Then** they display normally with no due date.

---

### User Story 2 - See todos on a month calendar (Priority: P1)

A visitor opens `/calendar` and sees the current month as a grid of weeks, Monday first. Each todo's title is shown in the cell of its due date. Todos without a due date are not shown. Today's cell is visually marked; completed todos appear struck through.

**Why this priority**: This is the main value of the feature.

**Independent Test**: Create todos with dates in the current month, one without a date, one completed; open `/calendar` and check cells, marking and strike-through.

**Acceptance Scenarios**:

1. **Given** a todo due on a day in the current month, **When** the visitor opens `/calendar`, **Then** its title appears in that day's cell.
2. **Given** a todo with no due date, **When** the visitor opens `/calendar`, **Then** it appears nowhere on the calendar.
3. **Given** the current month, **When** the calendar is shown, **Then** weeks start on Monday and today's cell is visually marked (and also identifiable to assistive technology, not by colour alone).
4. **Given** a completed todo with a due date, **When** the calendar is shown, **Then** its title is struck through.

---

### User Story 3 - Move between months via the URL (Priority: P2)

Previous and next controls change the month shown. The URL carries the month (for example `/calendar?month=2026-12`), so reloading or sharing the link shows the same month.

**Why this priority**: Navigation makes the calendar useful beyond the current month.

**Independent Test**: Click next, check the heading and URL; reload; open the URL directly.

**Acceptance Scenarios**:

1. **Given** the calendar at December 2026, **When** the visitor activates "next", **Then** January 2027 is shown and the URL says `month=2027-01`.
2. **Given** the calendar, **When** the visitor activates "previous", **Then** the earlier month is shown and the URL updates.
3. **Given** the URL `/calendar?month=2026-12`, **When** it is loaded or reloaded, **Then** December 2026 is shown.

---

### Edge Cases

- Month grids: months that start on Sunday (the first week has six leading days from the previous month), leap-year February (29 days), and month boundaries (December to January, year change).
- Leading and trailing cells from adjacent months are shown empty of todos' month context; whether they show todos from the adjacent month is treated as shown in their own date cell (see Assumptions).
- Several todos on the same day: all titles are shown in that cell.
- Missing or invalid `month` parameter (e.g. `month=abc`, `month=2026-13`, `month=1899-12`, `month=2101-01`): the current month is shown. Valid years are 1900-2100.
- A due date in the past is allowed.
- A due date must not shift by a day because of the browser's time zone (date only, no time).

## Requirements *(mandatory)*

### Acceptance Criteria (verbatim from the brief)

- **AC1**: The `todos` collection gains an optional `dueDate` field (date only, no time), with a migration. Existing todos keep working with no due date.
- **AC2**: When adding a todo, the user can optionally pick a due date; the list shows the due date next to the title.
- **AC3**: A calendar page at `/calendar` shows the current month as a grid of weeks (Monday first), with each todo's title in its due-date cell. Todos without a due date are not shown on the calendar.
- **AC4**: Previous / next month controls change the month shown; the URL reflects the month (e.g. `/calendar?month=2026-12`) so it can be reloaded or shared.
- **AC5**: Today's date cell is visually marked; completed todos are shown struck through on the calendar.
- **AC6**: Unit tests cover month-grid generation (month boundaries, leap February, a month starting on Sunday); Playwright tests cover AC2–AC4.

### Functional Requirements

- **FR-001** (AC1): The todo record MUST support an optional due date holding a calendar day only (no time), delivered with a migration that applies cleanly to an empty database; existing todos MUST continue to work with no due date.
- **FR-002** (AC2): The add form MUST offer an optional due-date input; submitting with it empty MUST still create a todo.
- **FR-003** (AC2): The list MUST show a todo's due date next to its title when it has one, and nothing when it does not.
- **FR-004** (AC3): `/calendar` MUST show a month as a grid of whole weeks, Monday first, defaulting to the current month (determined in the browser, see FR-013).
- **FR-005** (AC3): Each todo's title MUST appear in the cell for its due date; todos without a due date MUST NOT appear.
- **FR-006** (AC4): Previous and next controls MUST change the month shown and update the URL `month=YYYY-MM`; loading a URL with that parameter MUST show that month.
- **FR-007** (AC4): A missing or invalid `month` parameter MUST fall back to the current month. A valid `month` is `YYYY-MM` with year 1900-2100 and month 01-12; anything else is invalid. Previous/next controls MUST NOT move outside this window.
- **FR-008** (AC5): Today's cell MUST be visually marked and also exposed non-visually (e.g. accessible label); completed todos MUST be struck through on the calendar.
- **FR-009** (AC6): Month-grid generation MUST be a pure, unit-tested function covering month boundaries, leap February and a month starting on Sunday.
- **FR-010** (AC6): End-to-end tests MUST cover AC2–AC4 at desktop and phone sizes on Chromium and WebKit, using role or label locators.
- **FR-011**: The due date MUST be validated as a real calendar date; an invalid value MUST be rejected with a visible message.
- **FR-012**: A due date MUST be settable only when a todo is created. There MUST be no UI or update path to add, change or clear it afterwards.
- **FR-013**: The server MUST render the month grid without deciding what "today" is. After hydration the browser MUST mark today's cell and, when `month` is missing or invalid, select the current month in the browser's local time zone (e.g. client-side navigation to `?month=YYYY-MM`).
- **FR-014**: The list and `/calendar` MUST link to each other, and `/calendar` MUST have a "Today" control that returns to the current month.
- **FR-015**: A day cell MUST show all titles due that day, wrapped, with the cell growing in height; titles MUST NOT be truncated or hidden behind a "more" control, including at phone width.

### Key Entities

- **Todo**: existing entity (title, completed state, creation time) gaining an optional due date, a calendar day with no time or zone.
- **Month grid**: derived view of a month as weeks of seven days (Monday to Sunday), each day cell holding its date, whether it belongs to the shown month, whether it is today, and the todos due that day.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A visitor can add a todo with a due date in one form submission and see the date in the list immediately.
- **SC-002**: 100% of todos with a due date in the shown month appear in the correct day cell; 0% of undated todos appear.
- **SC-003**: Moving to any month by control, or by opening a shared link, shows the same month; reload never changes it.
- **SC-004**: Every row of the month grid has exactly 7 days starting Monday, for every month tested including leap February and Sunday-start months.
- **SC-005**: Todos existing before the feature display with no errors and no date.

## Assumptions

- "Today" and all dates use the browser's local time zone (today is determined client-side, FR-013); due dates are stored and compared as plain `YYYY-MM-DD` days.
- Access rules are unchanged from F1 (open until sign-in work, F4).
- Leading/trailing days from adjacent months are shown (visually de-emphasized) to complete the weeks, and todos due on those days are shown in them.
- Todos are shown in the calendar regardless of completed state; completed ones are struck through.
- Within a cell, todos are ordered by creation, oldest first.
- Out of scope: week/day views, drag and drop, time of day, time zones beyond the browser's local zone, reminders, recurring todos.
