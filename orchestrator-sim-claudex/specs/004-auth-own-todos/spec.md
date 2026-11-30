# Feature Specification: Sign-in with Payload users; each user sees only their own todos

**Feature Branch**: `n/a` (no branch created; issue #41)

**Created**: 2026-11-30

**Status**: Draft

**Risk tier**: high (authentication and data access). The engine must not merge this PR; a human reviews and merges.

**Input**: User description: "F4 (issue #41, tier high): Sign-in with Payload users; each user sees only their own todos. App in todo-cal."

## Clarifications

### Session 2026-11-30

- Q: Which user account records can a signed-in user read, update or delete through the API and admin panel (FR-016)? → A: Self only: read, update and delete only your own user record; sign-up open to signed-out visitors; unlock, forgot-password and other admin-only operations refused (D24).
- Q: What happens after repeated failed sign-ins (FR-017)? → A: Keep lockout (5 attempts, 10 minutes) but map the locked error to the same generic "Email or password is incorrect" message and status (D25).
- Q: How can AC3's "required" owner hold while FR-009 keeps legacy ownerless todos in storage? → A: Nullable owner column; "required" is enforced by the server: on create the owner is always set from the signed-in user, field access blocks owner updates, read access filters owner equals the requesting user; legacy rows stay NULL and invisible (D26).
- Q: Can ordinary signed-up users open the Payload admin panel at /admin? → A: No. /admin is blocked for everyone (users `access.admin` returns false); the app's own pages are the only UI (D27).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Create an account and sign in (Priority: P1)

A new person opens the app, is sent to the sign-in page, follows a link to sign up with an email and password, and lands on their (empty) todo list. Later they sign out, and sign back in with the same email and password.

**Why this priority**: Nothing else in this feature works without a signed-in user.

**Independent Test**: Sign up with a fresh email, check the empty list is shown; sign out; check `/` redirects to sign-in; sign in again and check the list is shown.

**Acceptance Scenarios**:

1. **Given** a signed-out visitor on the sign-up page, **When** they enter a new email and a valid password and submit, **Then** an account is created, they are signed in and see their todo list.
2. **Given** an existing account, **When** someone tries to sign up with the same email, **Then** sign-up fails with a clear message that the email cannot be used, and no second account is created.
3. **Given** a signed-out visitor on the sign-in page, **When** they enter a correct email and password, **Then** they are signed in and see their todo list.
4. **Given** the sign-in page, **When** the visitor enters a wrong password for an existing email, or an email that has no account, **Then** they see the same generic message (e.g. "Email or password is incorrect") and the page does not reveal which case occurred.
5. **Given** a signed-in user, **When** they activate "Sign out", **Then** their session is cleared, they are returned to the sign-in page, and reloading or going back to `/` or `/calendar` does not show their todos.

---

### User Story 2 - Pages require sign-in (Priority: P1)

A signed-out visitor who opens `/` or `/calendar` (with or without a `month` parameter) is redirected to the sign-in page instead of seeing any todos.

**Why this priority**: Without it, todos are visible to anyone.

**Independent Test**: With no session, open `/`, `/calendar` and `/calendar?month=2026-12`; each ends on the sign-in page and shows no todo titles.

**Acceptance Scenarios**:

1. **Given** a signed-out visitor, **When** they open `/`, **Then** they are redirected to the sign-in page.
2. **Given** a signed-out visitor, **When** they open `/calendar` or `/calendar?month=2026-12`, **Then** they are redirected to the sign-in page.
3. **Given** a session that has expired or was cleared, **When** the visitor loads either page, **Then** they are redirected to the sign-in page.

---

### User Story 3 - Each user sees and changes only their own todos (Priority: P1)

Two people use the app. Each one's list and calendar show only the todos they created. Neither can see, toggle, or delete the other's todos, through the pages or by calling the API directly.

**Why this priority**: This is the data-access guarantee the feature exists for.

**Independent Test**: User A adds a todo with a due date; user B adds a different one. Each sees only their own in the list and on the calendar. Via the API, B cannot list, read, update or delete A's todo.

**Acceptance Scenarios**:

1. **Given** users A and B each with their own todos, **When** A opens the list or the calendar, **Then** only A's todos appear; likewise for B.
2. **Given** a signed-in user, **When** they add a todo, **Then** it belongs to them, even if the request names another user as owner.
3. **Given** user B signed in, **When** B lists todos via the API, **Then** none of A's todos are returned.
4. **Given** user B signed in, **When** B requests A's todo by id, or tries to update or delete it, **Then** the request fails (403 or 404) and A's todo is unchanged.
5. **Given** a signed-out client, **When** it tries to create, list, read, update or delete todos via the API, **Then** it is refused or receives no todos.
6. **Given** todos that existed before this feature (no owner), **When** any user, signed in or not, lists them via the pages or the API, **Then** they are not shown.

---

### Edge Cases

- Email letter case and surrounding spaces: `A@Example.com ` and `a@example.com` are the same account for sign-up and sign-in.
- Sign-up with an invalid email or a password that fails the password rule shows a clear message next to the field; nothing is created.
- Signing out in one tab: the other tab's next page load or API call is treated as signed out.
- A signed-in user who opens the sign-in or sign-up page is sent to `/`.
- A client-supplied `owner` on create is ignored; an `owner` change on update is ignored or refused, so a user cannot move a todo to someone else or take one over.
- Update or delete of another user's todo by id, and of a non-existent id, look the same to the requester (no way to probe which ids exist).
- Bulk update/delete via the API (with a `where` filter) only affects the requester's own todos.
- Ownerless (legacy) todos are never returned, including through `/calendar` and via the API's `where` filters.
- Repeated failed sign-ins: after 5 failures the account is locked for 10 minutes, but every attempt (including with the correct password while locked) shows the same generic message and status as a wrong password (D25).
- A signed-in user who opens `/admin` is refused; no user can use the admin panel (D27).
- A user listing or requesting other users' account records via the API gets only their own record, or 403/404 (D24).
- HTML in an email or error message is shown as literal text.

## Requirements *(mandatory)*

### Acceptance Criteria (verbatim from the brief)

- **AC1**: Sign-up (email + password) and sign-in pages on the frontend, using Payload's `users` auth; sign-out clears the session. Errors (wrong password, duplicate email) show a clear message without revealing whether an email exists on sign-in.
- **AC2**: `/` and `/calendar` require sign-in; signed-out visitors are redirected to the sign-in page.
- **AC3**: `todos` gain a required `owner` relationship to `users`, set on the server from the signed-in user on create (a client-supplied owner is ignored), with a migration. Existing ownerless todos are not visible to anyone.
- **AC4**: Payload access control on `todos`: read, update and delete only where `owner` equals the requesting user; create only when signed in. Enforced in collection `access`, not only in the UI.
- **AC5**: API tests prove user B cannot list, read by id, update or delete user A's todos (expect 403/404 or empty results) via the REST API.
- **AC6**: Playwright journeys at desktop and phone: two users each see only their own todos in the list and on the calendar.

### Functional Requirements

- **FR-001** (AC1): The frontend MUST have a sign-up page (email and password) that creates an account in the app's existing user accounts and signs the new user in.
- **FR-002** (AC1): The frontend MUST have a sign-in page (email and password) that starts a session for valid credentials. The sign-in and sign-up pages MUST link to each other.
- **FR-003** (AC1): Every failed sign-in (wrong password, unknown email) MUST show the same generic message, and the response MUST NOT let a visitor tell whether the email has an account.
- **FR-004** (AC1): Sign-up with an email that already has an account MUST fail with a clear message and MUST NOT create or change any account.
- **FR-005** (AC1): A "Sign out" control MUST be available on `/` and `/calendar` when signed in; using it MUST end the session on the server and in the browser, after which todo pages and the todo API treat the visitor as signed out.
- **FR-006** (AC2): `/` and `/calendar` (any query string) MUST redirect a signed-out visitor to the sign-in page before any todo data is read or sent.
- **FR-007** (AC3): Each todo MUST have an owner (a user account), delivered with a migration that applies cleanly to an empty database and to a database holding F1/F2 todos. The owner column is nullable in storage so legacy rows keep NULL; "required" is enforced by the server: on create the owner is always set from the signed-in user, owner updates are blocked by field access, and read access filters owner equals the requesting user, which never matches NULL (D26).
- **FR-008** (AC3): On create, the server MUST set the owner to the signed-in user, ignoring any owner the client sends. The owner MUST NOT be changeable afterwards through the API or the pages.
- **FR-009** (AC3): Todos without an owner (created before this feature) MUST NOT be returned to anyone through the pages or the API; they are kept in storage, not deleted.
- **FR-010** (AC4): Server-side access rules on todos MUST allow read, update and delete only of todos whose owner is the requesting user, and create only for a signed-in user. Pages MUST read todos with these rules applied (never bypassing them for user requests), per Constitution IV.
- **FR-011** (AC5): Automated API tests MUST show that user B cannot list, read by id, update or delete user A's todos (403/404 or empty results), and that A's todo is unchanged afterwards; they MUST also cover a signed-out client and a client-supplied owner on create.
- **FR-012** (AC6): End-to-end journeys MUST show two users each seeing only their own todos in the list and on the calendar, at desktop and phone sizes on Chromium and WebKit, using role or label locators.
- **FR-013**: Passwords MUST be at least 8 characters; shorter passwords are rejected at sign-up with a clear message. Passwords are never shown, logged or stored in plain text.
- **FR-014**: Emails MUST be treated case-insensitively and with surrounding spaces trimmed for sign-up and sign-in.
- **FR-015**: A signed-in user visiting the sign-in or sign-up page MUST be sent to `/`. After a successful sign-in or sign-up the user MUST land on `/`.
- **FR-016**: Server-side access rules on user accounts MUST allow a signed-in user to read, update and delete only their own user record (id equals the requester); listing returns only that record, and requests for other users' records fail (403 or 404) or return nothing. Create (sign-up) MUST be open to signed-out visitors. Unlock, forgot-password and other admin-only operations MUST be refused. API tests MUST show user B cannot list, read, update or delete user A's account record (D24).
- **FR-017**: After 5 consecutive failed sign-ins, an account MUST be locked for 10 minutes. A sign-in attempt on a locked account MUST return the same generic "Email or password is incorrect" message and the same status as a wrong password or unknown email, so the response does not reveal that the email exists or is locked. A test MUST show that a locked account gets the identical response (D25).
- **FR-018**: The Payload admin panel (`/admin`) MUST be closed to every user (users `access.admin` returns false); the app's own pages are the only UI (D27).

### Key Entities

- **User**: an account with an email (unique, case-insensitive) and a password; already exists in the app for the admin panel and is now also used for frontend sign-in.
- **Todo**: existing entity (title, completed, optional due date, creation time) gaining a required owner, a reference to one User (nullable in storage, required and set by the server on create, never changeable; D26). Legacy todos have no owner (NULL) and are hidden from everyone.
- **Session**: the signed-in state of a browser, started by sign-in or sign-up and ended by sign-out or expiry.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A new person can sign up and see their empty todo list in a single form submission.
- **SC-002**: In tests with two users, 0 of user A's todos are ever shown to user B, in the list, on the calendar, or via any API list, read, update or delete call; 100% of B's attempts to change A's todos leave them unchanged.
- **SC-003**: 100% of signed-out visits to `/` and `/calendar` end on the sign-in page with no todo titles in the response.
- **SC-004**: The sign-in failure message and response are identical for a wrong password, for an unknown email, and for a locked account.
- **SC-005**: After sign-out, 0 todo data is shown on reload or back navigation without signing in again.
- **SC-006**: 0 legacy (ownerless) todos are shown to any user after the migration.

## Assumptions

- Accounts use the app's existing user accounts (the same ones the admin panel used); no new user type, roles or profile fields. The admin panel is closed to all users (D27).
- Sign-up is open: anyone can create an account. No email verification (that would need email, which is out of scope like password reset).
- Session length is the platform default (about two hours); no "remember me".
- Sign-in page path is `/sign-in`, sign-up is `/sign-up`; after sign-in the user always lands on `/` (no return-to parameter, avoiding open redirects).
- Duplicate email at sign-up is reported plainly ("An account with this email already exists" or similar), as the brief requires; only sign-in hides whether an email exists.
- Existing F1/F2 behaviour (adding, toggling, deleting, due dates, calendar navigation) is unchanged apart from being scoped to the signed-in user.
- Legacy ownerless todos are kept in storage but unreachable; no tool to claim or migrate them to a user.
- Out of scope: password reset email, OAuth/social login, roles/admin UI changes, sharing todos between users, email verification, account deletion.
