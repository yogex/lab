# Feature Specification: Responsive layout and end-to-end journeys

**Feature Branch**: `n/a` (no branch created; issue #40)

**Created**: 2026-11-30

**Status**: Draft

**Input**: User description: "F3 (issue #40, tier normal): The app works well on a phone and on a desktop, proven by end-to-end journeys at both sizes."

## Acceptance Criteria (verbatim from the brief)

- **AC1**: A shared header with navigation between the todo list (`/`) and the calendar (`/calendar`) on every page.
- **AC2**: At 375px width no page scrolls horizontally; the calendar remains usable (cells may show a count or truncated titles, and tapping a day shows that day's todos).
- **AC3**: Interactive controls (checkbox, delete, add, month navigation) have touch targets of at least 44×44px at phone size.
- **AC4**: Playwright journey tests run in both the `desktop` and `phone` projects: (a) add a todo with a due date, see it in the list and on the calendar; (b) complete it and see it struck through in both places; (c) delete it and see it gone from both.
- **AC5**: A Playwright test asserts no horizontal overflow at phone size on `/` and `/calendar`, and checks the 44px target size.

## Clarifications

### Session 2026-11-30

- Q: F2 FR-015 says day cells show all titles in full, never truncated; F3 AC2 allows a count or truncated titles on phone. Which wins? → A: F3 overrides F2 FR-015 at phone width only (count or truncated titles in cells, full list on tap); desktop keeps full titles. F2 tests and e2e specs are updated for this. [D18]
- Q: What does tapping a day do, and does it apply at desktop size? → A: Phone only: tapping selects the day and shows a panel under the grid; desktop cells are unchanged. Selection is local state, not in the URL. [D19]
- Q: Which controls must meet 44×44px at phone size? → A: Todo checkbox, delete button, add submit button, month Prev/Next/Today, header nav links, and calendar day cells. [D20]
- Q: What does "every page" mean for the shared header? → A: Only the two frontend pages (`/` and `/calendar`) via the frontend layout (not-found pages inside that layout get it too); not Payload `/admin`. [D21]
- Q: How does the header show the current page? → A: `aria-current="page"` on the active link plus a visual style; the link stays a tappable link; tests assert it by role. [D22]

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Navigate between list and calendar from any page (Priority: P1)

Every page shows the same header with links to the todo list and the calendar, and shows which one is current. (AC1)

**Why this priority**: Navigation is the base for every other journey.

**Independent Test**: Open `/` and `/calendar`; each shows the header; follow each link to the other page.

**Acceptance Scenarios**:

1. **Given** the list page, **When** the visitor uses the header link to the calendar, **Then** `/calendar` opens with the same header.
2. **Given** the calendar page, **When** the visitor uses the header link to the list, **Then** `/` opens with the same header.
3. **Given** any page of the app (including a calendar month other than the current one), **When** it loads, **Then** the header is present.

---

### User Story 2 - Use the app on a phone (Priority: P1)

On a 375px-wide screen the list and calendar fit without horizontal scrolling. Controls are easy to tap. On the calendar, a day cell may show only a count or truncated titles, and tapping a day shows that day's todos. (AC2, AC3)

**Why this priority**: Phone use is the core of this feature.

**Independent Test**: At 375px, open `/` and `/calendar` with several todos, including a long title and a busy day; check no horizontal scroll, tap a day, and measure controls.

**Acceptance Scenarios**:

1. **Given** a 375px viewport, **When** `/` or `/calendar` is open (with long titles and many todos on one day), **Then** the page does not scroll horizontally.
2. **Given** the calendar at 375px, **When** the visitor taps a day that has todos, **Then** that day's todos are shown in full.
3. **Given** phone size, **When** the visitor looks at the checkbox, delete, add submit, month navigation (previous, next, Today), header nav links and calendar day cells, **Then** each has a touch target of at least 44×44px.
4. **Given** desktop size, **When** pages load, **Then** the layout stays usable and the existing list and calendar behaviour is unchanged.

---

### User Story 3 - Proven end-to-end journeys at both sizes (Priority: P1)

Automated browser journeys cover the F1–F2 lifecycle of a todo at desktop and phone sizes. (AC4, AC5)

**Why this priority**: The feature's stated outcome is that this is proven, not assumed.

**Independent Test**: Run the end-to-end suite; the journey and layout tests pass in the desktop and phone projects.

**Acceptance Scenarios**:

1. **Given** a clean list, **When** the journey adds a todo with a due date, **Then** it is visible in the list and on the calendar's month and day.
2. **Given** that todo, **When** the journey completes it, **Then** it shows struck through in the list and on the calendar.
3. **Given** that todo, **When** the journey deletes it, **Then** it is gone from the list and from the calendar.
4. **Given** phone size, **When** the layout test visits `/` and `/calendar`, **Then** it asserts no horizontal overflow and that each interactive control is at least 44×44px.

### Edge Cases

- A very long title with no spaces must not widen the page at 375px.
- A day with many todos must not break the calendar layout at 375px.
- Navigating to a non-current month must keep the header and the no-overflow guarantee.
- The tap-a-day view is reachable by touch only; it must not rely on hover.
- At exactly 375px the page may not exceed the viewport width, including with the scrollbar absent.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Every frontend page (`/` and `/calendar`, via the frontend layout, including not-found pages in that layout) MUST show a shared header with links to the todo list (`/`) and the calendar (`/calendar`) (AC1). The Payload admin routes (`/admin`) are excluded.
- **FR-002**: The header MUST indicate the current page with `aria-current="page"` on the active link plus a visual style; the active link MUST remain a tappable link.
- **FR-003**: At 375px width, `/` and `/calendar` MUST NOT scroll horizontally (AC2).
- **FR-004**: At phone width only, calendar day cells MAY show a count or truncated titles (this overrides F2 FR-015 at phone width; desktop cells keep showing full titles), and tapping a day MUST select it and show that day's todos in full in a panel under the grid (AC2). Desktop cells are unchanged.
- **FR-005**: At phone size, the todo checkbox, delete button, add submit button, month Prev/Next/Today controls, header nav links and calendar day cells MUST each have a touch target of at least 44×44px (AC3).
- **FR-006**: Journey tests MUST run in the desktop and phone projects (AC4): add a todo with a due date and see it in the list and on the calendar; complete it and see it struck through in both; delete it and see it gone from both.
- **FR-007**: A test MUST assert no horizontal overflow at phone size on `/` and `/calendar`, and check the 44px target size (AC5).
- **FR-008**: Existing F1–F2 behaviour and tests MUST keep passing; desktop layout MUST stay usable. The only exception is F2 FR-015 at phone width (see FR-004); the affected F2 tests and e2e specs are updated accordingly.
- **FR-009**: The new tests MUST use role or label locators and pass on both Chromium and WebKit.

### Key Entities

None new. Todos and due dates from F1–F2 are used unchanged.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On a 375px screen, 100% of pages (`/`, `/calendar`) have no horizontal scrolling, including with long titles and busy days.
- **SC-002**: 100% of the listed controls are at least 44×44px at phone size.
- **SC-003**: A visitor can move between list and calendar in one tap/click from any page.
- **SC-004**: The add, complete, delete journey passes at desktop and phone sizes on both browser engines with no retries.

## Assumptions

- "desktop" and "phone" projects in the brief mean the existing desktop and phone Playwright projects (Chromium and WebKit variants, per the project rules).
- Phone size means a 375px-wide viewport for the layout assertions; the configured phone devices are used for journeys.
- "Struck through" on the calendar means the same completed styling used on the list.
- A day's todos on phone are shown in a panel under the calendar grid when the day is tapped (local state, not in the URL); the exact styling is a design choice for the plan.
- No data model, migration or access-rule changes are needed.
- Out of scope: dark mode, offline support, native app, visual regression snapshots.
