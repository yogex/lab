# Feature Specification: Responsive layout and desktop/phone journeys

**Feature Branch**: `claude/f3-responsive`

**Created**: 2026-11-29

**Status**: Draft

**Input**: GitHub issue #7 (tier: normal), "F3: Responsive layout; Playwright journeys for F1–F2 at desktop and phone sizes". The app works well on a phone and on a desktop, proven by end-to-end journeys at both sizes.

## Acceptance Criteria (verbatim from issue #7)

- **AC1**: A shared header with navigation between the todo list (`/`) and the calendar (`/calendar`) on every page.
- **AC2**: At 375px width no page scrolls horizontally; the calendar remains usable (cells may show a count or truncated titles, and tapping a day shows that day's todos).
- **AC3**: Interactive controls (checkbox, delete, add, month navigation) have touch targets of at least 44×44px at phone size.
- **AC4**: Playwright journey tests run in both the `desktop` and `phone` projects: (a) add a todo with a due date, see it in the list and on the calendar; (b) complete it and see it struck through in both places; (c) delete it and see it gone from both.
- **AC5**: A Playwright test asserts no horizontal overflow at phone size on `/` and `/calendar`, and checks the 44px target size.

**Out of scope (from issue)**: Dark mode, offline support, native app, visual regression snapshots. Also out of scope for the whole product (AGENTS.md): reminders, sharing, recurring todos, deployment.

## Clarifications

### Session 2026-11-29

- Q: At phone size, what should a calendar day cell show for its todos (FR-005, AC2)? → A: Only a count of that day's todos (e.g. "2"); the full list is shown when the day is tapped. Titles cannot be read in the ~50px columns of a 375px grid.
- Q: How should tapping a day show that day's todos (FR-006, AC2)? → A: A panel below the grid on the same page lists the day's todos (full titles, completed ones struck through). The selected day is in the URL, e.g. `/calendar?month=2026-11&day=2026-11-14`, like F2's `?month=`; Previous/Next month links leave out `day=`.
- Q: Should tapping a day to see its todos also work at desktop size, or only at phone size? → A: At every size. Desktop cells still show full titles as in F2, and clicking a day also opens the panel.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Move between the list and the calendar from any page (Priority: P1): AC1

Every page of the app (the todo list at `/` and the calendar at `/calendar`, including any `?month=` variant) shows the same header at the top. The header names the app and has two navigation links: "Todos" (to `/`) and "Calendar" (to `/calendar`). The link for the page the visitor is on is marked as the current page. This replaces the one-off links each page has today.

**Why this priority**: Navigation is the frame every other part of this feature sits in, and it is needed by the journeys in User Story 3.

**Independent Test**: Open `/`, `/calendar` and `/calendar?month=2026-12`; on each, check that the same header is present with both links, that the current page's link is marked current, and that each link reaches its page.

**Acceptance Scenarios**:

1. **Given** the visitor is on `/`, **When** the page loads, **Then** a header with a "Todos" link to `/` and a "Calendar" link to `/calendar` is shown, and "Todos" is marked as the current page. (AC1)
2. **Given** the visitor is on `/calendar` or `/calendar?month=2026-12`, **When** the page loads, **Then** the same header is shown, and "Calendar" is marked as the current page. (AC1)
3. **Given** the visitor is on `/`, **When** they activate "Calendar" in the header, **Then** `/calendar` opens; **and when** they activate "Todos", **Then** `/` opens. (AC1)
4. **Given** a phone-sized screen (375px wide), **When** any page loads, **Then** the header fits within the width with both links visible (no hidden menu needed) and each link is at least 44×44px. (AC1, AC2, AC3)

---

### User Story 2 - Use the app comfortably on a phone (Priority: P1): AC2, AC3, AC5

On a 375px-wide phone, neither page scrolls sideways. The todo list, add form and calendar all fit the width. The calendar stays a Monday-first month grid, but cells are compact: each in-month day with todos shows only a count of that day's todos (e.g. "2") instead of titles. Tapping a day shows that day's todos in full in a day panel below the grid on the same page, listing each todo's full title with completed ones struck through. The selected day is part of the URL (e.g. `/calendar?month=2026-11&day=2026-11-14`), so the day link is a plain link that can be shared or opened directly. The same day selection and panel also work at desktop size, where cells keep showing full titles as in F2. Every control a visitor touches (completion checkbox, delete button, add button, month Previous/Next, header links, and calendar day cells/buttons) has a touch target of at least 44×44px.

**Why this priority**: The issue's summary is that the app works well on a phone; this story is that promise.

**Independent Test**: At 375px width, open `/` with a long-titled dated todo and `/calendar` with several todos on one day, check the page is no wider than the screen, tap the busy day and read all its titles, and measure every listed control.

**Acceptance Scenarios**:

1. **Given** a 375px-wide screen and a todo whose title is 200 characters with no spaces, **When** the visitor opens `/`, **Then** the page does not scroll horizontally (document width ≤ screen width). (AC2, AC5)
2. **Given** a 375px-wide screen and three todos (one with a 200-character title) due on the same day of the shown month, **When** the visitor opens `/calendar`, **Then** the page does not scroll horizontally, all seven weekday columns are visible, and the busy day's cell shows the count "3" instead of titles. (AC2, AC5)
3. **Given** the situation in scenario 2, **When** the visitor taps that day, **Then** the URL gains that day (e.g. `?month=2026-11&day=2026-11-14`) and the day panel below the grid lists all three todos for that day with their full titles, with completed ones struck through. (AC2)
4. **Given** a day with no todos, **When** the visitor taps it, **Then** the day panel shows an empty message for that day and no error occurs. (AC2)
5. **Given** a 375px-wide screen, **When** the visitor views `/` with at least one todo and `/calendar`, **Then** the completion checkbox, delete button, add button, and Previous/Next month controls each measure at least 44px wide and 44px tall (the checkbox may meet this through its clickable label/area). (AC3, AC5)
6. **Given** a desktop-sized screen, **When** the visitor opens either page, **Then** the layout is unchanged in function: the calendar still shows todo titles in their cells as in F2 and nothing scrolls horizontally; clicking a day also opens the day panel, as at phone size. (AC2)

---

### User Story 3 - The full journey works at desktop and phone size (Priority: P1): AC4

A visitor adds a todo with a due date, sees it in the list and on the calendar, completes it and sees it struck through in both places, then deletes it and sees it gone from both. This journey is proven by automated browser tests that run at both desktop and phone sizes.

**Why this priority**: It is the issue's proof that F1 and F2 work at both sizes.

**Independent Test**: Run the journey tests in the `desktop` and `phone` projects; each part (a), (b), (c) passes in both.

**Acceptance Scenarios**:

1. **Given** an empty list, **When** the visitor adds "Journey todo" with a due date in the current month, **Then** it appears in the list with its date, and on `/calendar`, after selecting its due-date day, it is listed in the day panel (at desktop size its title also shows in the cell; at phone size the cell shows the count "1"). (AC4a)
2. **Given** that todo exists, **When** the visitor ticks its checkbox in the list, **Then** it is struck through in the list, and on `/calendar` it is shown struck through in the day panel for its day. (AC4b)
3. **Given** that todo exists, **When** the visitor deletes it from the list, **Then** it is gone from the list, and on `/calendar` it no longer appears on its day (the cell shows no title or count, and the day panel shows the empty message). (AC4c)
4. **Given** the journey, **When** the visitor moves between pages, **Then** they use the shared header links rather than typing URLs. (AC1, AC4)

---

### Edge Cases

- A title of 200 characters with no spaces, on both pages at 375px (must not force horizontal scroll).
- Many todos (e.g. 5+) due on the same day at phone size: the cell shows only the count and the day panel lists them all.
- A month needing six week rows (e.g. November 2026) at phone size still fits the width.
- Tapping a day in the leading/trailing outside-month cells: these carry no todos (F2 rule) and must not cause an error.
- A `day=` value that is invalid or not in the shown month (e.g. typed by hand): no day panel is shown and no error occurs.
- Navigating to another month after selecting a day: the Previous/Next links leave out `day=`, so no day from a different month is shown as selected.
- The phone project's real width may differ from 375px (Pixel 7 emulation is 412px wide); the no-overflow test must also hold at exactly 375px.
- Timezones: the journey's "current month" must use the browser's local date, as in F2.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Every page (`/`, `/calendar` and any `/calendar?month=` variant) MUST show one shared header containing the app name and navigation links "Todos" → `/` and "Calendar" → `/calendar`. (AC1)
- **FR-002**: The header link for the current page MUST be marked as current (visibly and to assistive technology). (AC1)
- **FR-003**: The header MUST fit at 375px width with both links visible and each link at least 44×44px. (AC1, AC3)
- **FR-004**: At a 375px viewport width, neither `/` nor `/calendar` MUST scroll horizontally, including with 200-character unbroken titles and with several todos on one day. (AC2)
- **FR-005**: At phone size, each in-month calendar cell with todos MUST show only the count of that day's todos (e.g. "2") instead of titles; days with no todos show no count. At desktop size, cells keep showing titles as in F2. (AC2)
- **FR-006**: At every screen size, activating (tapping/clicking) an in-month day MUST navigate to `/calendar?month=YYYY-MM&day=YYYY-MM-DD` and show a day panel below the grid listing that day's todos with full titles and completed ones struck through, or an empty message if it has none. Day cells MUST be plain links, so the selection is keyboard-operable, shareable and announced to assistive technology. The selected day MUST be marked as selected. Previous/Next month links MUST omit `day=`. An invalid `day=` or one outside the shown month MUST show no panel and cause no error. (AC2)
- **FR-007**: At phone size, the completion checkbox, delete button, add button, Previous/Next month controls and the tappable day cells MUST each have a touch target of at least 44×44px. (AC3)
- **FR-008**: At desktop size, existing F1/F2 behaviour MUST keep working; in particular, all existing tests stay green unchanged except where a test asserts the per-page navigation links that FR-001 replaces, which may be updated to target the shared header without weakening it. (AC1, AC2)
- **FR-009**: Automated journey tests for AC4 (a), (b), (c) MUST run and pass in both the `desktop` and `phone` projects (and in `phone-webkit` when CI enables it), each named after AC4. (AC4)
- **FR-010**: An automated test MUST assert, at 375px width, that `/` and `/calendar` have no horizontal overflow and that the controls in FR-007 are at least 44×44px; it is named after AC5. (AC5)
- **FR-011**: No data model or API change is introduced by this feature.

### Key Entities

- **Todo** (existing, unchanged): title, completed, optional due date. This feature only changes how todos are presented and navigated.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On both pages, at 375px width, the page width never exceeds the screen width (0 px of horizontal overflow) in all tested scenarios.
- **SC-002**: 100% of the listed interactive controls measure at least 44×44px at phone size.
- **SC-003**: The add → complete → delete journey passes at both desktop and phone sizes, with the todo's state matching in the list and on the calendar at every step.
- **SC-004**: From any page, a visitor reaches the other page in one tap/click.
- **SC-005**: At phone size, a visitor can read the full title of every todo due on a given day in at most one tap from the calendar.

## Assumptions

- "Phone size" is the `phone` project's viewport; the no-overflow and 44px checks are also run at exactly 375px width (e.g. by setting the viewport) so AC2's 375px is proven literally.
- The breakpoint between phone (count) and desktop (titles) cell presentation is a plain CSS width breakpoint chosen in planning; no UI framework is added (constitution VI).
- The shared header is the single place for page navigation; the per-page "Calendar"/"Todos" links from F1/F2 move into it.
- The page `<h1>` headings ("Todo + Calendar" and "Calendar") remain, so existing heading-based tests keep working.
- The journey uses a due date in the current month (browser local date) so the todo is visible on `/calendar` without changing month.
- Completing and deleting happen in the list only; the calendar stays read-only apart from selecting a day (a URL change, no client state).
- No change to the todos collection, so no migration is needed.
