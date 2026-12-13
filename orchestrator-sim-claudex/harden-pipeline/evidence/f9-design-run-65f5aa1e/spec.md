# Feature Specification: Archive my own todos

**Feature Branch**: `n/a` (no branch created; issue #56)

**Created**: 2026-12-04

**Status**: Draft

**Risk tier**: high (data access: ownership of a write action). HARDEN pipeline fixture for issue #56 (V12). The engine must not merge this PR; a human reviews and merges.

**Input**: User description: "F9 (issue #56, tier high, HARDEN): Archive my own todos. A signed-in user can archive one of their own todos and later restore it. Archived todos are hidden from the list and the calendar, and shown on an 'Archived' page. App in todo-cal."

## Clarifications

### Session 2026-12-04

- Q: When a signed-in user creates a todo through REST or GraphQL and sends `archived: true`, what should happen? → A: Ignore it. Field-level create access on `archived` returns false (as for `owner`), so a new todo is always stored as not archived; archive and restore stay an update by the owner only. [D1]

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Archive a todo from my list (Priority: P1)

A signed-in user has a todo they no longer want to see but don't want to delete. They activate "Archive" on that todo in their list. It disappears from the list and from the calendar, and nothing else changes.

**Why this priority**: This is the core of the feature; without it there is nothing to restore or list.

**Independent Test**: Sign in, add a todo with a due date, archive it from `/`; check it is gone from `/` and from `/calendar` for its month, and still gone after a reload.

**Acceptance Scenarios**:

1. **Given** a signed-in user with a todo on `/`, **When** they activate "Archive" on it, **Then** the todo is no longer shown on `/`, and stays hidden after a reload.
2. **Given** an archived todo with a due date, **When** the user opens `/calendar` for that month, **Then** the todo is not shown on its day.
3. **Given** an archived todo, **When** the user looks at their other todos, **Then** those todos, their completed state and due dates are unchanged.

---

### User Story 2 - See archived todos and restore one (Priority: P1)

The user opens the "Archived" page from the main navigation and sees the todos they archived. They activate "Restore" on one; it leaves the Archived page and is back on `/` (and on the calendar if it has a due date), exactly as it was before archiving.

**Why this priority**: Archiving without a way back would be a disguised delete; AC3 requires the page and the Restore button.

**Independent Test**: Archive a todo, open `/archived`, see it with a "Restore" button, restore it, then check it is gone from `/archived` and shown again on `/` and `/calendar` with its title, completed state and due date unchanged.

**Acceptance Scenarios**:

1. **Given** a signed-in user with archived todos, **When** they open `/archived`, **Then** they see each of their archived todos (title, completed state, due date if any) with a "Restore" button, and none of their non-archived todos.
2. **Given** a todo on `/archived`, **When** the user activates its "Restore" button, **Then** it is removed from `/archived` and is shown again on `/` (and on `/calendar` for its due date), with title, completed state and due date unchanged.
3. **Given** a signed-in user with no archived todos, **When** they open `/archived`, **Then** they see a clear empty message (e.g. "No archived todos").
4. **Given** a signed-out visitor, **When** they open `/archived`, **Then** they are redirected to the sign-in page and no todo data is sent.

---

### User Story 3 - Only the owner can archive or restore (Priority: P1)

Two people use the app. Neither can archive, restore or see archived todos belonging to the other, through the pages, the REST API or the GraphQL API.

**Why this priority**: The brief's tier is high because archiving is a write on user data; Constitution IV requires the server to enforce ownership.

**Independent Test**: As user B, try to archive and restore user A's todos through REST and GraphQL by id, and check A's `/archived` list; every attempt fails (403/404 or an error with no change) and A's todo is unchanged afterwards. B's `/archived` never shows A's todos.

**Acceptance Scenarios**:

1. **Given** user A's non-archived todo, **When** user B tries to archive it through REST or GraphQL, **Then** the request fails (403/404 or a GraphQL error), and A's todo is still not archived.
2. **Given** user A's archived todo, **When** user B tries to restore it through REST or GraphQL, **Then** the request fails and A's todo is still archived.
3. **Given** a signed-out client, **When** it tries to archive or restore any todo through REST or GraphQL, **Then** the request fails and nothing changes.
4. **Given** users A and B each with archived todos, **When** each opens `/archived`, **Then** each sees only their own archived todos.
5. **Given** user A, **When** they archive and restore their own todo through REST or GraphQL, **Then** it succeeds and the pages reflect the change.

---

### Edge Cases

- Archiving an already archived todo, or restoring a non-archived one, leaves it in the requested state and reports no error.
- Archiving or restoring a todo id that doesn't exist and one owned by another user look the same to the requester (no way to probe which ids exist), matching F4's behaviour for update and delete.
- A completed todo can be archived; restoring it keeps it completed. A todo with no due date can be archived and restored.
- Archiving or restoring a todo must not change its title, completed state, due date, owner or creation time.
- A bulk update through the API (with a `where` filter) can only archive or restore the requester's own todos.
- Todos created before this feature (after the migration) are not archived. A new todo starts not archived, even if the create request sends `archived: true` (the value is ignored, not rejected).
- Legacy ownerless todos stay hidden from everyone, including on `/archived`.
- The archive or restore request fails (network or server error): the todo stays where it was and the user sees a clear error message.
- Archive in one tab, then use the other tab's stale list: after a reload the todo is in the right place; acting on it uses the current server state.
- Long titles and HTML in a title are shown as literal text on `/archived`, as on `/`.

## Requirements *(mandatory)*

### Acceptance Criteria (verbatim from the brief)

- **AC1**: An `archived` flag on todos, default false, with a migration.
- **AC2**: Only the todo's owner can archive or restore it, through the UI, REST and GraphQL.
- **AC3**: `/` and `/calendar` hide archived todos; `/archived` lists the user's archived todos, with a Restore button.
- **AC4**: Playwright journeys at desktop and phone size.

### Functional Requirements

- **FR-001** (AC1): Each todo MUST have an "archived" yes/no value that is "no" by default, delivered with a migration that applies cleanly to an empty database and to a database holding F1-F4 todos; existing todos end up not archived.
- **FR-002** (AC1): A new todo MUST be stored as not archived. A create request that sends an archived value (including `archived: true`) through REST or GraphQL MUST NOT fail; the value is ignored because field-level create access on `archived` denies it (the same pattern as `owner`).
- **FR-003** (AC2): Archiving and restoring MUST be a change of the archived value on one todo, allowed only when the requesting user is the todo's owner. Server-side access rules MUST enforce this for every entry point (the app's pages, REST and GraphQL); pages MUST NOT bypass them for user requests (Constitution IV).
- **FR-004** (AC2): A non-owner or signed-out request to archive or restore a todo MUST fail (403 or 404 on REST, an error on GraphQL) and leave the todo unchanged. Another user's todo and a non-existent id MUST give the same response.
- **FR-005** (AC2): Automated API tests MUST show, for both REST and GraphQL, that the owner can archive and restore their todo, and that user B and a signed-out client cannot archive or restore user A's todo (A's todo is unchanged afterwards).
- **FR-006** (AC3): `/` MUST NOT show the signed-in user's archived todos; each non-archived todo on `/` MUST have an "Archive" control, named with the todo's title for assistive technology (as "Delete" is).
- **FR-007** (AC3): `/calendar` (any month) MUST NOT show archived todos.
- **FR-008** (AC3): `/archived` MUST require sign-in like `/` and `/calendar` (signed-out visitors are redirected to the sign-in page before any todo data is read), and MUST list only the signed-in user's archived todos, each with a "Restore" button named with the todo's title, and an empty message when there are none.
- **FR-009** (AC3): Activating "Restore" MUST make the todo not archived; it then leaves `/archived` and shows again on `/` and `/calendar`.
- **FR-010** (AC3): The main navigation MUST include a link to the Archived page, shown on `/`, `/calendar` and `/archived`, marked as current on `/archived`.
- **FR-011**: Archiving or restoring MUST NOT change any other value of the todo (title, completed state, due date, owner, creation time).
- **FR-012**: When an archive or restore request fails, the todo MUST stay where it was and the user MUST see a clear error message.
- **FR-013** (AC4): End-to-end journeys MUST cover archive from `/` (gone from `/` and `/calendar`), the `/archived` list, restore (back on `/` and `/calendar`), and two users each seeing only their own archived todos, at desktop and phone sizes on Chromium and WebKit, using role or label locators.

### Key Entities

- **Todo**: existing entity (owner, title, completed, optional due date, creation time) gaining an "archived" yes/no value, default no. Only the owner can change it.
- **User**: existing account; owns todos. No change.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user can archive a todo with one action from the list and restore it with one action from the Archived page.
- **SC-002**: 0 archived todos are shown on `/` or `/calendar`; 100% of a user's archived todos (and only theirs) are shown on `/archived`.
- **SC-003**: In tests with two users, 100% of B's attempts to archive or restore A's todos, through the pages, REST and GraphQL, fail and leave A's todos unchanged.
- **SC-004**: After an archive and restore round trip, the todo's title, completed state and due date are identical to before.
- **SC-005**: 100% of signed-out visits to `/archived` end on the sign-in page with no todo titles in the response.

## Assumptions

- Archiving uses the same owner-only update rule as F4; no new roles.
- The owner can also set the archived value directly through REST or GraphQL by updating an existing todo (that is how "archive" and "restore" are exposed there); there are no separate archive/restore endpoints, and the value cannot be set on create (see FR-002).
- The API's list of a user's own todos still returns archived todos, with their archived value, so API clients can filter; only the pages hide them. (`/archived` and the pages are the UI the brief asks for.)
- Archived todos can still be changed or deleted through the API by their owner; the `/archived` page offers only "Restore" (no toggle or delete there).
- The Archive control appears on the list (`/`) only, not on calendar entries.
- `/archived` shows todos in the same order as `/` (newest first).
- No confirmation dialog for archive: it is reversible.
- Out of scope (from the brief): bulk archive, auto-archive, sharing. Also out of scope: archive time stamps, searching archived todos.
