# Feature Specification: Todo list (list, add, complete, delete)

**Feature Branch**: `claude/f1-todos`

**Created**: 2026-11-29

**Status**: Draft

**Input**: GitHub issue #5 (tier: normal) — "F1: Todo collection; list, add, complete, delete". A visitor can manage a list of todos on the home page, stored in a Payload collection.

## Acceptance Criteria (verbatim from issue #5)

- **AC1**: A Payload collection `todos` exists with fields `title` (text, required, max 200 chars) and `completed` (checkbox, default false), plus a migration.
- **AC2**: The home page lists all todos, newest first, and shows an empty-state message when there are none.
- **AC3**: A user can add a todo by typing a title and pressing Enter or an Add button; it appears in the list without a full page reload. An empty or whitespace-only title is rejected with a visible message.
- **AC4**: A user can mark a todo complete (and back to not complete) with a checkbox; completed todos are visibly struck through; the state survives a page reload.
- **AC5**: A user can delete a todo; it disappears from the list and stays gone after reload.
- **AC6**: Playwright tests cover AC2–AC5; a unit test covers title validation.

## Clarifications

### Session 2026-11-29

- Q: How should the add form handle titles over 200 characters? → A: Accept longer text in the input (no `maxLength` attribute); on submit, reject it with a visible "200 characters max" message, using the same validation rule as the server.
- Q: Should the list update optimistically or only after the server confirms add/toggle/delete? → A: Update the list only after the server confirms the save; disable the control while the request is in flight (prevents double submits).
- Q: How is "newest first" ordered when two todos share the same creation time? → A: Sort by creation time descending, then by id descending as a tie-breaker.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See my todos (Priority: P1) — AC1, AC2

A visitor opens the home page and sees every stored todo, newest first. When there are no todos, they see a friendly empty-state message instead of a blank area.

**Why this priority**: Every other story depends on todos being stored and shown.

**Independent Test**: Seed todos in storage (or start with none), load the home page, check order and empty state.

**Acceptance Scenarios**:

1. **Given** no todos exist, **When** the visitor opens the home page, **Then** an empty-state message is shown and no list items are shown. (AC2)
2. **Given** todos "A" (created first) and "B" (created second) exist, **When** the visitor opens the home page, **Then** "B" is listed above "A". (AC2)
3. **Given** the stored todo record type, **Then** it has a required `title` of at most 200 characters and a `completed` flag that defaults to not completed, and the storage schema is created by a migration. (AC1)

---

### User Story 2 - Add a todo (Priority: P1) — AC3

The visitor types a title into an input and presses Enter or taps an Add button. The new todo appears at the top of the list immediately, without a full page reload, and the input is cleared.

**Why this priority**: Without adding, the list is useless.

**Independent Test**: From an empty list, add a todo by Enter and another by the Add button; both appear without navigation and persist after reload.

**Acceptance Scenarios**:

1. **Given** the home page, **When** the visitor types "Buy milk" and presses Enter, **Then** "Buy milk" appears at the top of the list without a full page reload. (AC3)
2. **Given** the home page, **When** the visitor types "Call Bob" and clicks/taps Add, **Then** "Call Bob" appears at the top of the list without a full page reload. (AC3)
3. **Given** the input is empty or contains only spaces/tabs, **When** the visitor presses Enter or Add, **Then** no todo is created and a visible message explains that a title is required. (AC3)
4. **Given** a title longer than 200 characters, **When** the visitor submits it, **Then** no todo is created and a visible message explains the 200-character limit (the input has no `maxLength`, so longer text can be typed and submitted). (AC1, AC3)

---

### User Story 3 - Complete / un-complete a todo (Priority: P2) — AC4

The visitor ticks a todo's checkbox to mark it complete; its title is shown struck through. Unticking returns it to not complete. The state is kept after reload.

**Why this priority**: Core todo value, but needs stories 1–2 first.

**Independent Test**: Add a todo, tick it, verify strike-through, reload, verify still ticked and struck; untick, reload, verify not struck.

**Acceptance Scenarios**:

1. **Given** a not-completed todo, **When** the visitor ticks its checkbox, **Then** the checkbox is checked and the title is visibly struck through. (AC4)
2. **Given** a completed todo, **When** the visitor reloads the page, **Then** it is still checked and struck through. (AC4)
3. **Given** a completed todo, **When** the visitor unticks it and reloads, **Then** it is unchecked and not struck through. (AC4)

---

### User Story 4 - Delete a todo (Priority: P2) — AC5

The visitor removes a todo with a delete control next to it. It disappears from the list and does not come back after reload.

**Why this priority**: Needed to keep the list tidy; depends on stories 1–2.

**Independent Test**: Add two todos, delete one, verify it is gone and the other remains, reload, verify again.

**Acceptance Scenarios**:

1. **Given** todos "A" and "B", **When** the visitor deletes "A", **Then** "A" disappears from the list and "B" remains. (AC5)
2. **Given** "A" was deleted, **When** the visitor reloads the page, **Then** "A" is still absent. (AC5)
3. **Given** the only todo is deleted, **Then** the empty-state message is shown. (AC2, AC5)

### Edge Cases

- Leading/trailing whitespace in a title is trimmed before saving; the trimmed title must be non-empty and at most 200 characters.
- A title of exactly 200 characters (after trimming) is accepted; 201 is rejected.
- If saving, toggling or deleting fails on the server, the visitor sees a visible error message and the list does not show a change that was not saved (the list updates only after the server confirms).
- Two todos created in the same millisecond keep a fixed order: the higher id is listed first.
- The validation message clears once the visitor submits a valid title.
- Long titles wrap rather than cause horizontal scrolling at 375px width.
- Titles are shown as plain text (any markup typed by the visitor is not interpreted).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001** (AC1): The system MUST store todos with a required text `title` (max 200 characters) and a `completed` flag defaulting to false, and MUST ship a migration that creates this storage.
- **FR-002** (AC1): Title validation (required, non-whitespace, ≤200 characters after trimming) MUST be enforced on the server, not only in the browser, and MUST be implemented as a reusable rule that can be unit tested on its own.
- **FR-003** (AC2): The home page MUST list all todos ordered newest first: by creation time descending, then by id descending as a tie-breaker.
- **FR-004** (AC2): The home page MUST show an empty-state message when there are no todos.
- **FR-005** (AC3): Users MUST be able to add a todo by pressing Enter in the title input or activating an Add button; the new todo MUST appear in the list without a full page reload. The title input MUST NOT set a `maxLength`; over-200 titles are rejected on submit by the shared validation rule (FR-002) with a visible message.
- **FR-006** (AC3): Empty or whitespace-only titles MUST be rejected with a visible message, and no todo is created.
- **FR-007** (AC4): Each todo MUST have a checkbox that toggles `completed` both ways; completed todos MUST be shown struck through; the state MUST persist across reload.
- **FR-008** (AC5): Each todo MUST have a delete control; deleting MUST remove it from the list and from storage so it stays gone after reload.
- **FR-009** (Constitution V): The todos collection MUST declare explicit access rules. Until sign-in exists (F4), anonymous visitors may read, create, update and delete todos.
- **FR-010** (Constitution VI): The page MUST work from 375px to desktop width without horizontal scrolling, and the checkbox, Add and delete controls MUST be at least 44px touch targets. Controls MUST have accessible names (e.g. the delete control names the todo it deletes).
- **FR-011** (AC6): Playwright tests MUST cover AC2–AC5 on desktop and phone projects, and a unit test MUST cover title validation; each test is named after the AC it proves.
- **FR-012** (AC3–AC5): Add, toggle and delete MUST update the list only after the server confirms the change (no optimistic updates). The triggering control MUST be disabled while its request is in flight, so repeated Enter/clicks cannot create duplicates.

### Key Entities

- **Todo**: one item on the list. Attributes: `title` (required text, 1–200 characters after trimming), `completed` (yes/no, default no), creation time (used for newest-first ordering, with the auto-incrementing id as tie-breaker). Not linked to any user in this feature.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A visitor can add a todo in a single action (type + Enter or Add) and see it in the list in under 1 second on a local run, with no page navigation.
- **SC-002**: 100% of add, complete/un-complete and delete actions are still reflected after a page reload.
- **SC-003**: 100% of empty, whitespace-only and over-200-character titles are rejected with a visible message, both from the page and when sent directly to the server.
- **SC-004**: All AC2–AC5 journeys pass at both phone (375px) and desktop sizes with no horizontal scrolling.

## Assumptions

- There is no sign-in yet (F4); all visitors share one global todo list and have full access to it. Per-user data and access restriction arrive with F4.
- "Newest first" means by creation time (ties broken by id, descending); completing a todo does not change its position.
- Deleting happens immediately without a confirmation dialog or undo (not requested in the issue).
- Editing a todo's title is not part of this feature.
- No pagination: "lists all todos" means every todo is shown; volume is expected to be small.
- Out of scope: due dates and calendar (F2), sign-in and per-user data (F4), reminders, sharing, recurring todos, deployment.
