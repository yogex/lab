# Feature Specification: Todo collection; list, add, complete, delete

**Feature Branch**: `n/a` (no branch created; issue #38)

**Created**: 2026-11-30

**Status**: Draft

**Input**: User description: "F1 (issue #38, tier normal): A visitor can manage a list of todos on the home page, stored in a Payload collection."

## Clarifications

### Session 2026-11-30

- Q: Should the `todos` collection's access rules be open or restricted until F4? → A: Open read, create, update and delete for now, with a code comment that F4 must tighten it (gap issue #42). [D7]
- Q: How should the UI behave when a toggle or delete request fails? → A: Wait for the server before updating the list; show an error on failure; no optimistic update. [D8]
- Q: Tie-break for newest-first ordering when creation timestamps are equal? → A: Sort by createdAt descending, then id descending. [D5]
- Q: Where are the 200-character limit and trimming enforced, and how is the error shown? → A: One shared, unit-tested validation function used by the Payload field (server) and the client form, with an inline error tied to the input. [D6]

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See my todos (Priority: P1)

A visitor opens the home page and sees all todos, newest first. With no todos, a friendly empty-state message is shown instead.

**Why this priority**: Without a list there is nothing to add to, complete or delete; it is the base of the feature.

**Independent Test**: Open the home page with zero and with several todos; check the message and the order.

**Acceptance Scenarios**:

1. **Given** no todos exist, **When** the visitor opens the home page, **Then** an empty-state message is shown and no list items.
2. **Given** several todos exist, **When** the visitor opens the home page, **Then** all are listed, newest first.

---

### User Story 2 - Add a todo (Priority: P1)

A visitor types a title and presses Enter or the Add button. The todo appears in the list without a full page reload. An empty or whitespace-only title is rejected with a visible message.

**Why this priority**: Creating todos is the core value.

**Independent Test**: Type a title, submit by Enter and by button; submit blank text.

**Acceptance Scenarios**:

1. **Given** the home page, **When** the visitor types "Buy milk" and presses Enter, **Then** "Buy milk" appears at the top of the list without a full page reload.
2. **Given** the home page, **When** the visitor types a title and clicks Add, **Then** the todo appears at the top of the list without a full page reload and the input is cleared.
3. **Given** the input is empty or only whitespace, **When** the visitor submits, **Then** no todo is created and a visible message explains the title is required.
4. **Given** a title longer than 200 characters, **When** the visitor submits, **Then** it is rejected with a visible message and no todo is created.

---

### User Story 3 - Complete and un-complete a todo (Priority: P2)

A visitor ticks a checkbox to mark a todo complete; it shows struck through. Unticking returns it to not complete. The state persists after reload.

**Why this priority**: Tracking progress is the second most valuable action.

**Independent Test**: Tick a todo, reload, check it remains ticked and struck through; untick, reload.

**Acceptance Scenarios**:

1. **Given** an incomplete todo, **When** the visitor ticks its checkbox, **Then** its title is struck through.
2. **Given** a completed todo, **When** the visitor unticks it, **Then** the strike-through is removed.
3. **Given** a todo changed either way, **When** the page is reloaded, **Then** the state is unchanged.

---

### User Story 4 - Delete a todo (Priority: P2)

A visitor deletes a todo; it disappears immediately and stays gone after reload.

**Why this priority**: Keeps the list tidy; independent of the other actions.

**Independent Test**: Delete a todo, check it vanishes, reload.

**Acceptance Scenarios**:

1. **Given** a todo in the list, **When** the visitor deletes it, **Then** it disappears from the list.
2. **Given** a todo was deleted, **When** the page is reloaded, **Then** it is still gone.

---

### Edge Cases

- Title of exactly 200 characters is accepted; 201 is rejected.
- Title with leading/trailing whitespace: surrounding whitespace is trimmed before saving.
- Two todos with identical titles are both allowed.
- Server rejects a request (e.g. failed add, toggle or delete): a visible error is shown and the list is not left showing a state that was not stored. The UI never updates optimistically; it changes only after the server confirms.
- Two todos with the same creation timestamp are ordered by id descending, so the order is stable.
- Page usable on phone and desktop widths.

## Requirements *(mandatory)*

### Acceptance Criteria (verbatim from brief)

- **AC1**: A Payload collection `todos` exists with fields `title` (text, required, max 200 chars) and `completed` (checkbox, default false), plus a migration.
- **AC2**: The home page lists all todos, newest first, and shows an empty-state message when there are none.
- **AC3**: A user can add a todo by typing a title and pressing Enter or an Add button; it appears in the list without a full page reload. An empty or whitespace-only title is rejected with a visible message.
- **AC4**: A user can mark a todo complete (and back to not complete) with a checkbox; completed todos are visibly struck through; the state survives a page reload.
- **AC5**: A user can delete a todo; it disappears from the list and stays gone after reload.
- **AC6**: Playwright tests cover AC2–AC5; a unit test covers title validation.

### Functional Requirements

- **FR-001** (AC1): The system MUST store todos in a `todos` collection with `title` (text, required, max 200 characters) and `completed` (checkbox, default false).
- **FR-002** (AC1): The schema change MUST ship with a migration that applies cleanly to an empty database.
- **FR-003** (AC2): The home page MUST list all todos, newest first (createdAt descending, then id descending as tie-break).
- **FR-004** (AC2): The home page MUST show an empty-state message when there are no todos.
- **FR-005** (AC3): Users MUST be able to add a todo by pressing Enter in the title field or activating an Add button.
- **FR-006** (AC3): A newly added todo MUST appear in the list without a full page reload.
- **FR-007** (AC3): An empty or whitespace-only title MUST be rejected with a visible message, and nothing is stored.
- **FR-008** (AC1, AC3): A title over 200 characters MUST be rejected with a visible message.
- **FR-014** (AC1, AC3, AC6): Title trimming and the required/200-character rules MUST live in one shared pure validation function, used by both the Payload `title` field validation (server) and the client form. The error MUST show inline, tied to the input (reachable by label or role).
- **FR-009** (AC4): Users MUST be able to toggle a todo's completed state with a checkbox, in both directions.
- **FR-010** (AC4): Completed todos MUST be visibly struck through; completed state MUST persist across reload.
- **FR-011** (AC5): Users MUST be able to delete a todo; it is removed from the list and stays removed after reload.
- **FR-012** (AC6): Playwright tests MUST cover AC2–AC5 (desktop and phone, Chromium and WebKit, using role/label locators), and a unit test MUST cover title validation.
- **FR-009a** (AC4, AC5): Toggle and delete MUST wait for the server response before the list changes; on failure a visible error is shown and the list stays as it was.
- **FR-013**: Todo data is shared and not per-user in this feature (sign-in is F4). The `todos` collection allows open read, create, update and delete, with a code comment that F4 must tighten access (gap issue #42).

### Key Entities

- **Todo**: A single task. Attributes: title (required text, up to 200 characters), completed (yes/no, starts as no), creation time (used for newest-first ordering).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A visitor can add a todo and see it in the list in under 5 seconds, without the page reloading.
- **SC-002**: 100% of blank or whitespace-only submissions are rejected with a visible message and create no todo.
- **SC-003**: After complete, un-complete or delete, reloading the page shows the same state in 100% of cases.
- **SC-004**: All of the above work at desktop and phone widths in Chromium and WebKit.

## Assumptions

- Visitors are anonymous; all visitors share one list (per-user data is F4).
- "Newest first" means by creation time, most recent on top.
- Titles are trimmed of surrounding whitespace before validation and storage.
- The 200-character limit is counted after trimming.
- Delete needs no confirmation step (not requested).
- Out of scope: due dates and calendar (F2); sign-in and per-user data (F4); reminders, sharing, recurring todos, deployment.
- Constitution applies: tests first, schema changes via migration, no secrets committed.
