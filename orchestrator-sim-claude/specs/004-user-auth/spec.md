# Feature Specification: Sign-in with Payload users; each user sees only their own todos

**Feature Branch**: `claude/f4-auth`

**Created**: 2026-11-29

**Status**: Draft

**Risk tier**: high (authentication and data access). The engine must not merge this PR; a human reviews and merges.

**Input**: GitHub issue #8 (tier: high), "F4: Sign-in with Payload users; each user sees only their own todos". People sign in with Payload's `users` collection, and each person sees and changes only their own todos.

## Acceptance Criteria (verbatim from issue #8)

- **AC1**: Sign-up (email + password) and sign-in pages on the frontend, using Payload's `users` auth; sign-out clears the session. Errors (wrong password, duplicate email) show a clear message without revealing whether an email exists on sign-in.
- **AC2**: `/` and `/calendar` require sign-in; signed-out visitors are redirected to the sign-in page.
- **AC3**: `todos` gain a required `owner` relationship to `users`, set on the server from the signed-in user on create (a client-supplied owner is ignored), with a migration. Existing ownerless todos are not visible to anyone.
- **AC4**: Payload access control on `todos`: read, update and delete only where `owner` equals the requesting user; create only when signed in. Enforced in collection `access`, not only in the UI.
- **AC5**: API tests prove user B cannot list, read by id, update or delete user A's todos (expect 403/404 or empty results) via the REST API.
- **AC6**: Playwright journeys at desktop and phone: two users each see only their own todos in the list and on the calendar.

**Out of scope (from issue)**: Password reset email, OAuth/social login, roles/admin UI changes, sharing todos between users. Also out of scope for the whole product (AGENTS.md): reminders, sharing, recurring todos, deployment.

## Clarifications

### Session 2026-11-29

- Q: Payload locks an account after repeated failed sign-ins (maxLoginAttempts 5) with a distinct "locked" error that only occurs for existing emails. How should lockout work? → A: Keep Payload's lockout, but a locked account returns the same "Email or password is incorrect." message and the same status as wrong-password and unknown-email attempts.
- Q: How long should a sign-in session last? → A: 7 days (`tokenExpiration: 604800`). Flagged for the human owner to confirm.
- Q: Can accounts created through open sign-up use the Payload admin panel at `/admin`? → A: Yes. Same accounts and the same owner-only rules apply in `/admin`; users may read and update only their own user record, and no list of all users is exposed. Flagged for the human owner to confirm this exposure is acceptable.
- Q: When a user deletes their own user record (REST API or `/admin`), what happens to their todos? → A: The deletion is allowed; their todos stay in the database with no owner and are visible to no one (same rule as pre-feature ownerless todos). No cascade delete.
- Q: Where are the 8-character password minimum and email format check enforced? → A: Both on the server in the `users` collection (so direct `POST /api/users` calls are also checked) and in the sign-up form.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Create an account, sign in and sign out (Priority: P1): AC1

A new visitor opens the sign-up page, enters an email and a password, and gets an account; they are then signed in and land on their (empty) todo list. A returning visitor opens the sign-in page, enters their email and password, and lands on their list. A signed-in person can sign out from the shared header on any page; after that, the app treats them as signed out. When something goes wrong, a clear message is shown next to the form: on sign-up, an email that already has an account is reported as such; on sign-in, a wrong password and an unknown email produce the same message (e.g. "Email or password is incorrect."), so the sign-in page never reveals whether an email has an account.

**Why this priority**: Every other part of this feature depends on people having an identity.

**Independent Test**: Sign up with a new email, sign out, sign in again with the same credentials, then try a wrong password, an unknown email, and signing up with the same email again; check each outcome and message.

**Acceptance Scenarios**:

1. **Given** a signed-out visitor on the sign-up page, **When** they submit a new email and a valid password, **Then** an account is created, they are signed in, and they land on `/` showing an empty list. (AC1)
2. **Given** an account exists for `a@example.test`, **When** a visitor submits the sign-up form with `a@example.test`, **Then** no second account is created and a clear message says that email already has an account. (AC1)
3. **Given** an account exists, **When** a visitor signs in with its email and correct password, **Then** they land on `/` and see their own todos. (AC1)
4. **Given** an account exists, **When** a visitor signs in with its email and a wrong password, **Then** they stay on the sign-in page and see "Email or password is incorrect." (or equivalent single message). (AC1)
5. **Given** no account exists for `nobody@example.test`, **When** a visitor signs in with that email, **Then** they see exactly the same message as in scenario 4, and the response gives no other hint (status, wording, field highlighting) that differs from scenario 4. (AC1)
6. **Given** a signed-in user, **When** they choose "Sign out" in the header, **Then** the session is cleared, they are taken to the sign-in page, and opening `/` or `/calendar` afterwards redirects to sign-in; REST requests made with the old browser session are treated as signed out. (AC1, AC2)
7. **Given** a visitor submits the sign-up or sign-in form with an empty email, a malformed email or an empty password, **Then** a clear message is shown and nothing is submitted for an account change. (AC1)

---

### User Story 2 - The app is only for signed-in people (Priority: P1): AC2

The todo list (`/`) and the calendar (`/calendar`, including `?month=` and `?day=` variants) can only be used when signed in. A signed-out visitor who opens either page is redirected to the sign-in page. After signing in they return to the page they originally asked for (or `/` if none). The sign-in and sign-up pages link to each other. A signed-in person who opens the sign-in or sign-up page is sent to `/`.

**Why this priority**: Without this gate, the per-user data rules have no visible front door.

**Independent Test**: In a fresh browser with no session, open `/` and `/calendar?month=2026-12`; each redirects to sign-in; signing in returns to the requested page.

**Acceptance Scenarios**:

1. **Given** a signed-out visitor, **When** they open `/`, **Then** they are redirected to the sign-in page and no todo data is shown or sent to the browser. (AC2)
2. **Given** a signed-out visitor, **When** they open `/calendar` or `/calendar?month=2026-12`, **Then** they are redirected to the sign-in page. (AC2)
3. **Given** a visitor redirected from `/calendar?month=2026-12`, **When** they sign in successfully, **Then** they land on `/calendar?month=2026-12`. (AC2)
4. **Given** a signed-in user, **When** they open the sign-in or sign-up page, **Then** they are sent to `/`. (AC1, AC2)

---

### User Story 3 - Each person sees and changes only their own todos (Priority: P1): AC3, AC4, AC5, AC6

Every todo belongs to exactly one person: the one who created it. The owner is decided on the server from the signed-in session, never from what the browser sends. Lists, the calendar, and every read, update and delete through the API only ever reach the requesting person's own todos. Todos created before this feature (which have no owner) are kept in the database but are visible to no one. These rules are enforced in the backend's access control, so they hold no matter how a request is made, and they are proven by API tests and by two-user browser journeys at desktop and phone sizes.

**Why this priority**: This is the core privacy promise of the feature.

**Independent Test**: Create users A and B; A adds todos (one with a due date); B checks list, calendar and REST API and cannot see or change A's todos, and vice versa.

**Acceptance Scenarios**:

1. **Given** user A is signed in, **When** A creates a todo, **Then** the todo's owner is A. (AC3)
2. **Given** user A is signed in, **When** A creates a todo through the REST API with `owner` set to user B's id, **Then** the todo is created with owner A (the supplied owner is ignored). (AC3)
3. **Given** user A owns a todo, **When** A updates it through the REST API trying to set `owner` to B, **Then** the owner stays A. (AC3, AC4)
4. **Given** a todo with no owner exists (created before this feature), **When** any signed-in user lists todos, reads it by id, opens `/` or `/calendar`, **Then** it is not visible to them, and they cannot update or delete it. (AC3, AC4)
5. **Given** a signed-out client, **When** it tries to list, read, create, update or delete todos through the REST API, **Then** create is rejected (401/403), list returns no todos, and read/update/delete by id are rejected (401/403/404). (AC4)
6. **Given** user A owns todo T, **When** user B, via the REST API, lists todos, reads T by id, updates T, or deletes T, **Then** the list does not contain T, the read returns 403 or 404, the update returns 403 or 404 and T is unchanged, and the delete returns 403 or 404 and T still exists for A. (AC4, AC5)
7. **Given** users A and B each have their own todos, some with due dates in the current month, **When** each signs in (desktop and phone sizes), **Then** each sees only their own todos in the list and on the calendar (including the day panel), and never the other's. (AC6)

---

### Edge Cases

- Sign-in with the email in different letter case (e.g. `A@Example.test`) matches the same account; sign-up with a different case of an existing email is a duplicate.
- Leading/trailing spaces in the email are ignored.
- Repeated wrong-password attempts: the message stays the same. The backend's lockout stays on (Payload default, 5 failed attempts), and a locked account gets the same "Email or password is incorrect." message and the same response status as wrong-password and unknown-email attempts, so lockout never reveals whether an email exists.
- A session that has expired (sessions last 7 days): the next page load redirects to sign-in, and a list action (add/toggle/delete) that fails because of an expired session shows a clear message rather than silently failing.
- Bulk REST operations (update/delete with a `where` filter) by user B must not touch A's todos.
- Filtering or sorting by `owner` in a REST query must not reveal other users' todos.
- Depth/population of the `owner` relationship must not expose other users' details (e.g. password hash or other users' emails) in todo responses.
- Two users signed in in separate browsers at the same time do not see each other's changes.
- The Payload admin panel (`/admin`) is reached with the same `users` accounts, including ones created by open sign-up; the same todo access rules apply there, and a user can see and edit only their own user record (no list of all users).
- A user deletes their own user record (REST API or `/admin`): the deletion is allowed, and their todos stay in the database with no owner, visible to no one (no cascade delete).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The frontend MUST provide a sign-up page (email + password) and a sign-in page (email + password) that use the existing `users` collection's built-in authentication; no second user store. (AC1)
- **FR-002**: A successful sign-up MUST create a `users` account and sign the person in; a successful sign-in MUST start a session (an HTTP-only cookie) that lasts 7 days (`tokenExpiration: 604800`). Both then go to the originally requested page or `/`. (AC1, AC2)
- **FR-003**: Sign-up with an email that already has an account MUST fail with a clear message saying so, and MUST NOT create or change any account. (AC1)
- **FR-004**: Sign-in with a wrong password, sign-in with an unknown email, and sign-in to an account locked after repeated failures MUST all produce the same visible message ("Email or password is incorrect.") and an indistinguishable response (same status) to the browser. Payload's login lockout stays enabled (default `maxLoginAttempts`). (AC1)
- **FR-005**: Sign-up MUST reject an empty or malformed email and a password shorter than 8 characters, with a clear message. These checks MUST be enforced on the server in the `users` collection (so a direct `POST /api/users` is also rejected) and also in the sign-up form for an immediate message. (AC1)
- **FR-006**: The shared header MUST, when signed in, show the signed-in email and a "Sign out" control (at least 44×44px at phone size, per constitution VI). Sign-out MUST clear the session cookie on the server and in the browser and go to the sign-in page. (AC1)
- **FR-007**: `/` and `/calendar` (any query string) MUST check the session on the server and redirect signed-out visitors to the sign-in page before any todo data is loaded or rendered. (AC2)
- **FR-008**: Signed-in visitors to the sign-in or sign-up page MUST be redirected to `/`. The redirect-back target MUST only be a same-site relative path (no open redirect). (AC2)
- **FR-009**: The `todos` collection MUST gain an `owner` field: a relationship to `users`, required for every todo created from now on. (AC3)
- **FR-010**: On create, the server MUST set `owner` to the signed-in user, ignoring any client-supplied `owner`. On update, `owner` MUST NOT be changeable by the client. (AC3)
- **FR-011**: A migration MUST add the `owner` column; existing todos keep no owner and MUST NOT be deleted or assigned to anyone. Generated types MUST be regenerated. (AC3)
- **FR-012**: `todos` collection `access` MUST be: read, update and delete limited to documents whose `owner` equals the requesting user (no access when signed out; ownerless todos match no one); create allowed only when signed in. (AC3, AC4)
- **FR-013**: Server pages MUST load todos with the requesting user's identity applied to access control (not with access checks bypassed), so the list and calendar show only the user's own todos. (AC4, AC6)
- **FR-014**: The `users` collection MUST declare explicit `access` (constitution V): anyone may create an account (sign-up); a signed-in user may read, update and delete only their own user record, including in `/admin` (no list of all users). Deleting a user record does not delete or reassign their todos; those todos become ownerless and are visible to no one. (AC1, AC4)
- **FR-015**: Automated REST API tests, each named after AC5, MUST prove that user B cannot list (empty or without A's todos), read by id (403/404), update (403/404, unchanged) or delete (403/404, still present) user A's todos, and that a client-supplied owner on create is ignored. (AC3, AC5)
- **FR-016**: Playwright journeys named after AC6 MUST run in the `desktop` and `phone` projects (and `phone-webkit` when CI enables it): two users each add todos with due dates and each sees only their own in the list and on the calendar. (AC6)
- **FR-017**: Existing F1–F3 tests MUST keep passing. Tests that use the list or calendar may be changed only to sign in first (e.g. via a shared test helper creating a fresh user); their assertions MUST NOT be weakened. (AC2)
- **FR-018**: No credentials are committed; test users are created at test time with generated emails and passwords (constitution IV).

### Key Entities

- **User** (existing `users` collection, auth enabled): email (unique, case-insensitive), password (stored hashed by the backend). Owns zero or more todos.
- **Todo** (existing, extended): title, completed, optional due date, and new **owner** (reference to one User; empty only for todos created before this feature or whose owner deleted their account, which are visible to no one).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A new person can create an account and reach their empty list in under 1 minute.
- **SC-002**: In 100% of tested cases, a user sees zero todos belonging to another user or to no user, in the list, on the calendar and through the API.
- **SC-003**: 100% of cross-user attempts to read, update or delete another user's todo by id are refused, and the target todo is unchanged afterwards.
- **SC-004**: Signed-out visitors reach no todo data: 100% of visits to `/` and `/calendar` while signed out end on the sign-in page.
- **SC-005**: Sign-in failure messages are identical for wrong-password and unknown-email attempts in 100% of tested cases.
- **SC-006**: The two-user journey passes at both desktop and phone sizes.

## Assumptions

- Sign-up is open to anyone (no invite, no email verification); email verification and password reset are out of scope.
- After sign-up the person is signed in immediately.
- Minimum password length is 8 characters; no other complexity rule.
- Sessions last 7 days (`tokenExpiration: 604800`) instead of the backend default of 2 hours; the backend's default login lockout stays on, and a locked account's sign-in response is identical to a wrong-password response (see FR-004). The 7-day lifetime is flagged for the human owner.
- On sign-up the duplicate-email message necessarily reveals that the email has an account; AC1's non-disclosure requirement applies to sign-in only, as the issue states.
- "Required owner" is enforced for all todos created or saved after this feature; at the database level the column must allow empty values so that existing ownerless rows survive the migration (AC3: kept but visible to no one).
- Sign-in, sign-up and sign-out pages are under the frontend (e.g. `/sign-in`, `/sign-up`); exact paths are chosen in planning.
- No roles are introduced; every account is a normal user, and the admin panel uses the same accounts (including open sign-ups) and the same todo and user access rules (roles/admin UI changes are out of scope). Exposing `/admin` to open sign-up accounts is flagged for the human owner.
- The shared header from F3 is where sign-out lives; signed-out pages show the header without the Todos/Calendar navigation, or with it pointing to sign-in, as decided in planning.
