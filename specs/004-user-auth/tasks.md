---

description: "Task list for 004-user-auth (GitHub issue #8, risk tier high)"
---

# Tasks: Sign-in with Payload users; each user sees only their own todos

**Input**: Design documents from `specs/004-user-auth/` (spec.md, plan.md, research.md R1–R11, data-model.md, contracts/rest-api.md, contracts/auth-pages-ui.md, quickstart.md)

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Risk tier**: **high**. The engine must not merge. A human reviews and merges. Items flagged for the human owner (7-day sessions, `/admin` open to self-registered accounts, unknown-email timing residual from research R3) go in the PR description (T050).

**Tests**: REQUIRED by AC5, AC6 and Constitution II. **Every AC (AC1–AC6) has at least one Vitest unit test and at least one Playwright test.** Each test title starts with its `ACn:`. New e2e tests go in `test.describe('F4 …')` blocks so they are not confused with F1–F3 `ACn:` tests. `playwright.config.ts` runs every spec in `todo-cal/tests/e2e/` in **both** the `desktop` and `phone` projects (plus `phone-webkit` in CI). Do **not** filter new specs to one project. An e2e task is done only when its tests pass on `desktop` **and** `phone`. Write each test task before the code it covers, and check that it FAILS first.

**Schema / migration**: One schema change, `todos.owner`. T036 creates migration `todos_owner`, T037 regenerates `src/payload-types.ts` and the import map, and both go **in the same commit** as the field (T035) (AGENTS.md rule). `users` has no DB change (data-model.md "User" › Schema change).

**Organization**: Tasks are grouped by user story. Every task cites the AC(s) it serves. Constrained fields cite `data-model.md` `Entity.field`. All paths are relative to the repo root. Run commands from `todo-cal/`.

**Order note**: plan.md "Order of work" puts the `owner` field first. This list instead puts the e2e signed-in fixture first (Phase 2), before todos access is closed (US3). That keeps F1–F3 e2e green at every step, which is what the plan's order is for.

## Format: `[ID] [P?] [Story] Description (ACn)`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: The user story the task belongs to (US1–US3)

## Exact strings (from contracts/; tests rely on them)

Sign-up: h1 + form + button `Create account` · link `Sign in` · inputs `Email`, `Password` (hint `At least 8 characters.`)
Sign-in: h1 + form + button `Sign in` · link `Create account`
Messages (`role=alert`): `Enter your email.` · `Enter a valid email address.` · `Enter a password.` · `Password must be at least 8 characters.` · `An account with this email already exists.` · `Could not create the account. Please try again.` · `Email or password is incorrect.` · `Your session has ended. Please sign in again.` (+ link `Sign in` → `/sign-in?next=/`)
Header signed in: `nav` `Main`, `span.site-user` email, `button` `Sign out` · signed out: app name only
Redirect: `/sign-in?next=<encodeURIComponent(path+query)>`
Owner validate message: `Owner is required`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Confirm a green baseline before any change.

- [X] T001 Run `pnpm install`, `pnpm typecheck`, `pnpm lint`, `pnpm test:unit` and `pnpm test:e2e` in `todo-cal/` to confirm the F1–F3 baseline is green in `desktop` and `phone`. Create `todo-cal/.env` with a random `PAYLOAD_SECRET` if it is missing (quickstart.md "Prerequisites"), and never commit it (baseline for AC1–AC6; Constitution II/IV)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Open sign-up on `users` and give every e2e test a signed-in fresh user. All three stories need this. It does not close todos access yet, so F1–F3 stay green.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [X] T002 [P] Create the pure module `todo-cal/src/lib/authMessages.ts` (research.md R3/R4, contracts/auth-pages-ui.md) exporting the message constants `SIGN_IN_FAILED`, `EMAIL_TAKEN`, `SIGN_UP_FAILED`, `PASSWORD_TOO_SHORT`, `EMAIL_REQUIRED`, `EMAIL_INVALID`, `PASSWORD_REQUIRED` and `SESSION_EXPIRED`, using the exact strings above. Add `signInErrorMessage(_err: unknown): string`, which always returns `SIGN_IN_FAILED`, and `signUpErrorMessage(err: unknown): string`: a ValidationError on path `email` with "already registered" text maps to `EMAIL_TAKEN`, path `password` maps to its own message, and anything else maps to `SIGN_UP_FAILED`. No Payload runtime imports (AC1; FR-003, FR-004)
- [X] T003 [P] Create the pure module `todo-cal/src/lib/authForm.ts` (research.md R4/R8) exporting `normalizeEmail` (trim + lowercase, data-model.md `User.email`), `validateEmail`, `validatePassword` (data-model.md `User.password`), `validateSignUp`, `validateSignIn` (non-empty email/password only, no length rule) and `safeNextPath(raw)`. Each validator returns a message constant from T002 or `null`. `safeNextPath` follows the rules in research.md R8 and falls back to `/` (AC1, AC2; FR-005, FR-008). Depends on T002
- [X] T004 [P] Extract the existing ValidationError shape-restoring `afterError` logic from `todo-cal/src/collections/Todos.ts` into `todo-cal/src/lib/errorShape.ts` and make `Todos` import it with no change in behaviour (plan.md "Design Notes" › afterError). Existing F1 400-shape e2e tests must stay green (AC1, AC3; FR-005)
- [X] T005 [P] Create the pure access functions in `todo-cal/src/access/users.ts` (research.md R6, data-model.md "User" › Access): `anyone` (always true), `signedIn` (`Boolean(req.user)`), `selfOnly` (`req.user ? { id: { equals: req.user.id } } : false`) (AC1, AC4; FR-014)
- [X] T006 Update `todo-cal/src/collections/Users.ts` (research.md R2/R3/R4/R6). Set `auth: { tokenExpiration: 604800, maxLoginAttempts: 5, lockTime: 600000, cookies: { sameSite: 'Lax', secure: process.env.NODE_ENV === 'production' && process.env.COOKIE_SECURE !== '0' } }` with sessions left on (data-model.md `User.sessions`, `User.loginAttempts`, `User.lockUntil`). Set `access: { create: anyone, read: selfOnly, update: selfOnly, delete: selfOnly, admin: signedIn }` (FR-014). Add `hooks.beforeValidate`: on `create`, or on `update` when `'password' in data`, normalise `data.email` with `normalizeEmail` (data-model.md `User.email`) and throw `ValidationError` on path `password` with `PASSWORD_TOO_SHORT` when the password is not a string of ≥ 8 characters (data-model.md `User.password`); it must not run on login. Add `hooks.afterError`: shape restoration from T004, then rewrite `LockedAuth`/`AuthenticationError` to `{ errors: [{ message: SIGN_IN_FAILED }] }` with status 401 (FR-004) (AC1, AC4; FR-002, FR-004, FR-005, FR-014). Depends on T002, T003, T004, T005
- [X] T007 Update `todo-cal/scripts/e2e-server.sh` to `export COOKIE_SECURE=0` before `pnpm build`/`pnpm start`, so the HTTP-only cookie works on `http://localhost:3100` (research.md R2) (AC1, AC2, AC6)
- [X] T008 [P] Create `todo-cal/tests/e2e/helpers/auth.ts` (research.md R11): `newCredentials(testInfo)` returns `{ email: 'e2e-<project>-<random>@example.test', password: <random 16 chars> }`, generated at runtime (FR-018); `signUpViaApi(request, creds)` (`POST /api/users` then `POST /api/users/login`, returning the user id); `signInViaUi(page, creds)`; `newUserContext(browser, baseURL, testInfo)` returns `{ context, page, request, creds, userId }` for a second signed-in user; `anonRequest(playwright, baseURL)`. No test titles here (helpers for AC1–AC6)
- [X] T009 Create `todo-cal/tests/e2e/fixtures.ts` (research.md R11) extending Playwright `test` with the option `signedIn` (default `true`) and an auto fixture that, when `signedIn`, creates a fresh user via `signUpViaApi(context.request, …)`. Override the `request` fixture with `context.request` so `page` and API helpers share one cookie jar, and expose `user: { id, email, password }`. Re-export `expect` (AC2, AC6; FR-017, FR-018). Depends on T008
- [X] T010 Change **only the import line** of `todo-cal/tests/e2e/todos.spec.ts`, `calendar.spec.ts`, `layout.spec.ts`, `journey.spec.ts` and `smoke.spec.ts` so `test`/`expect` come from `./fixtures` (type imports such as `Page`/`Locator` may stay on `@playwright/test`). No assertion, title or step may change (FR-017; Constitution II). Run `pnpm test:e2e`: all F1–F3 tests must be green in `desktop` and `phone` (AC2, AC6). Depends on T006, T007, T009

**Checkpoint**: `pnpm typecheck`, `pnpm lint`, `pnpm test:unit` and `pnpm test:e2e` are green. Each e2e test now runs as its own fresh signed-in user.

---

## Phase 3: User Story 1 - Create an account, sign in and sign out (Priority: P1) 🎯 MVP — AC1

**Goal**: `/sign-up` and `/sign-in` pages over Payload `users` auth. Sign-out lives in the header. One sign-in failure message covers wrong password, unknown email and locked accounts, and the duplicate-email message appears on sign-up.

**Independent Test**: Sign up a new email → land on `/` with "No todos yet." → Sign out → sign in again → wrong password, unknown email, and 6× wrong + correct all show `Email or password is incorrect.` → sign up the same email in a different case → `An account with this email already exists.`

### Tests for User Story 1 (write first, must FAIL)

- [X] T011 [P] [US1] Write unit tests in `todo-cal/tests/unit/authForm.test.ts` (data-model.md `User.email`, `User.password`): `AC1: normalizeEmail trims and lowercases " A@Example.test "`; `AC1: validateEmail rejects empty and malformed emails with the contract messages`; `AC1: validatePassword rejects empty and 7-character passwords and accepts 8`; `AC1: validateSignUp returns the first error, or null when valid`; `AC1: validateSignIn checks only non-empty values and applies no length rule` (AC1; FR-005)
- [X] T012 [P] [US1] Write unit tests in `todo-cal/tests/unit/authMessages.test.ts`: `AC1: signInErrorMessage returns "Email or password is incorrect." for AuthenticationError, LockedAuth and unknown errors`; `AC1: signUpErrorMessage maps a duplicate-email ValidationError to the email-taken message`; `AC1: signUpErrorMessage maps a password ValidationError to its message`; `AC1: signUpErrorMessage maps any other error to the generic message` (AC1; FR-003, FR-004)
- [X] T013 [P] [US1] Write Playwright tests in a `test.describe('F4 sign-up and sign-in', …)` block in the new file `todo-cal/tests/e2e/auth.spec.ts`, using `test.use({ signedIn: false })` from `./fixtures` and fresh `newCredentials` per test, running in `desktop` and `phone`. Tests: `AC1: sign-up with a new email signs in and lands on an empty list` (URL `/`, "No todos yet.", header shows the email); `AC1: sign-up with an existing email in another case shows the email-taken message and creates no account` (` A@Example.test ` form → `An account with this email already exists.`; `POST /api/users/login` with the original password still works, and only one account exists); `AC1: sign-up validates empty or malformed email and a short password` (each contract message; the email value is kept and the password cleared); `AC1: sign-in with correct credentials lands on the list`; `AC1: wrong password and unknown email show the same single message` (identical `role=alert` text, the same `aria-invalid` state on both inputs, URL stays `/sign-in`); `AC1: a locked account shows the same message as a wrong password` (its own fresh user: 6 wrong attempts and then the correct password all show `Email or password is incorrect.`); `AC1: sign-in validates an empty email or password` (AC1; FR-001–FR-005). Depends on T009
- [X] T014 [P] [US1] Write Playwright tests in a `test.describe('F4 sign-out and header', …)` block in `todo-cal/tests/e2e/auth.spec.ts` (signed-in fixture), running in `desktop` and `phone`: `AC1: the header shows the signed-in email and a Sign out button at least 44×44` (use `expectMinTarget`, and at 375px with a 60-char email `expectNoHorizontalScroll` from `helpers/layout.ts`); `AC1: signed-out pages show the app name without the Main nav or Sign out`; `AC1: sign out clears the session and the old cookie gets no todos` (save `context.cookies()` before; click `Sign out` → URL `/sign-in`; `/` redirects to sign-in; an anon request context with the saved `payload-token` gets 403 or 0 docs from `GET /api/todos`, and `GET /api/users/me` gives `user: null`) (AC1, AC2; FR-002, FR-006). Same file as T013, so write it after T013
- [X] T015 [P] [US1] Write Playwright REST tests in a `test.describe('F4 users REST', …)` block in the new file `todo-cal/tests/e2e/access-api.spec.ts`, running in `desktop` and `phone`, per contracts/rest-api.md "Users" (data-model.md `User.email`, `User.password`): `AC1: POST /api/users stores the email trimmed and lowercased`; `AC1: POST /api/users rejects a duplicate email in any case with 400 on path email`; `AC1: POST /api/users rejects a 7-character password with 400 and the password message`; `AC1: POST /api/users rejects a malformed email with 400 on path email`; `AC1: login failures for wrong password, unknown email and locked account return an identical 401 body` (compare status and the full JSON body across all three) (AC1; FR-003–FR-005). Depends on T008

### Implementation for User Story 1

- [X] T016 [US1] Make T011, T012 and T015 pass by completing the logic in `todo-cal/src/lib/authForm.ts`, `todo-cal/src/lib/authMessages.ts` and `todo-cal/src/collections/Users.ts` (from T002, T003, T006) as needed (AC1; FR-003–FR-005)
- [X] T017 [P] [US1] Create the server-only helper `todo-cal/src/lib/session.ts` (`import 'server-only'` if available, otherwise a comment) per research.md R7: `getSessionUser()` returns `payload.auth({ headers: await headers() }).user ?? null`, and `requireUser(nextPath)` calls `redirect('/sign-in?next=' + encodeURIComponent(nextPath))` when there is no user and returns the user otherwise (AC1, AC2; FR-007)
- [X] T018 [US1] Create `todo-cal/src/app/(frontend)/(auth)/actions.ts` (`'use server'`) per research.md R1/R3/R4. `signIn(prev, formData)` runs `validateSignIn`, calls `login({ collection: 'users', config, email: normalizeEmail(...), password })` from `@payloadcms/next/auth`, maps any thrown error with `signInErrorMessage`, and returns `{ error, email }` (password never echoed). `signUp(prev, formData)` runs `validateSignUp`, calls `payload.create({ collection: 'users', data, overrideAccess: false })`, maps errors with `signUpErrorMessage`, then logs in. `signOut()` calls `logout({ config })` and redirects to `/sign-in`. On success, `redirect(safeNextPath(formData.get('next')))`, called **outside** `try/catch` (AC1, AC2; FR-001–FR-005, FR-008). Depends on T016
- [X] T019 [US1] Create the client component `todo-cal/src/app/(frontend)/(auth)/AuthForm.tsx` (`'use client'`, `useActionState`) with `mode: 'sign-in' | 'sign-up'` and `next: string` per contracts/auth-pages-ui.md. Include labelled `Email` (`type=email`, `autocomplete=email`) and `Password` (`autocomplete` `new-password`/`current-password`, with the hint on sign-up), a hidden `next`, a submit button, and a `role=alert` message. Run the same validators client-side before submit, use identical markup for every sign-in failure, keep the email after an error, and clear the password (AC1; FR-001, FR-004, FR-005). Depends on T018
- [X] T020 [US1] Create `todo-cal/src/app/(frontend)/(auth)/sign-up/page.tsx` and `todo-cal/src/app/(frontend)/(auth)/sign-in/page.tsx` (server components). Each reads `searchParams.next`, sanitises it with `safeNextPath`, and renders its `h1` and `<AuthForm>` plus the cross-link (`Sign in` / `Create account`) that carries `next` (AC1, AC2; FR-001). Depends on T019
- [X] T021 [US1] Make `todo-cal/src/app/(frontend)/layout.tsx` async. It calls `getSessionUser()` and passes `userEmail: string | null` to `SiteHeader`. Update `todo-cal/src/app/(frontend)/SiteHeader.tsx` per contracts/auth-pages-ui.md "Header". Signed in: the existing `Main` nav plus `span.site-user` (email) and `<form action={signOut}><button>Sign out</button></form>`. Signed out: the app name only. Keep `NAV_LINKS` and the F3 rules unchanged (AC1; FR-006). Depends on T017, T018
- [X] T022 [US1] Style `.auth-form` (single column, full-width inputs, button min-height 44px), `.site-user` (`overflow-wrap:anywhere`) and the Sign out button (min 44×44px) in `todo-cal/src/app/(frontend)/styles.css` (Constitution VI). Make T013 and T014 pass in `desktop` and `phone` (AC1; FR-006). Depends on T020, T021

**Checkpoint**: T011–T015 pass in `desktop` and `phone`, and F1–F3 are still green.

---

## Phase 4: User Story 2 - The app is only for signed-in people (Priority: P1) — AC2

**Goal**: `/` and `/calendar` (any query) redirect signed-out visitors to `/sign-in?next=…` before loading any todo data. Signing in returns to the requested page. Signed-in visitors on `/sign-in` or `/sign-up` go to `/`. There is no open redirect.

**Independent Test**: In a fresh context with no session, open `/` and `/calendar?month=2026-12`. Each redirects to sign-in. Signing in lands on `/calendar?month=2026-12`. While signed in, `/sign-in` goes to `/`.

### Tests for User Story 2 (write first, must FAIL)

- [X] T023 [P] [US2] Add unit tests to `todo-cal/tests/unit/authForm.test.ts` for `safeNextPath`: `AC2: safeNextPath keeps same-site paths such as "/" and "/calendar?month=2026-12&day=2026-12-03"`; `AC2: safeNextPath rejects "//evil.test", "https://evil.test", "/\\evil", backslashes and control characters`; `AC2: safeNextPath rejects /sign-in, /sign-up and /api targets`; `AC2: safeNextPath falls back to "/" for non-strings and empty values` (AC2; FR-008). Same file as T011, so write it after T011
- [X] T024 [P] [US2] Write Playwright tests in a `test.describe('F4 page gating', …)` block in `todo-cal/tests/e2e/auth.spec.ts` (`signedIn: false` for the signed-out cases), running in `desktop` and `phone`: `AC2: signed-out visitors to / are redirected to sign-in with no todo data` (URL `/sign-in?next=%2F`; a raw `request.get('/', { maxRedirects: 0 })` returns a 3xx with that `location`, and its body has no `.todo-list` markup); `AC2: signed-out visitors to /calendar and /calendar?month=2026-12 are redirected to sign-in`; `AC2: after sign-in the visitor returns to /calendar?month=2026-12`; `AC2: signed-in visitors to /sign-in and /sign-up are sent to /`; `AC2: an unsafe next such as //evil.test lands on / after sign-in` (AC1, AC2; FR-007, FR-008). Same file as T013/T014, so write it after them

### Implementation for User Story 2

- [X] T025 [US2] Make T023 pass by finishing `safeNextPath` in `todo-cal/src/lib/authForm.ts` (AC2; FR-008)
- [X] T026 [US2] Gate `todo-cal/src/app/(frontend)/page.tsx`: call `const user = await requireUser('/')` before any query (FR-007) (AC2). Depends on T017
- [X] T027 [US2] Gate `todo-cal/src/app/(frontend)/calendar/page.tsx`: build `nextPath` from the `month`/`day` search params (`/calendar`, `/calendar?month=…`, `/calendar?month=…&day=…`) and call `requireUser(nextPath)` before any query (AC2; FR-007). Depends on T017
- [X] T028 [US2] In `todo-cal/src/app/(frontend)/(auth)/sign-in/page.tsx` and `sign-up/page.tsx`, redirect to `/` when `getSessionUser()` returns a user (research.md R9). Make T024 pass in `desktop` and `phone`, with F1–F3 still green (AC1, AC2; FR-008). Depends on T020, T025, T026, T027

**Checkpoint**: T023 and T024 pass in `desktop` and `phone`, and US1 and F1–F3 are still green.

---

## Phase 5: User Story 3 - Each person sees and changes only their own todos (Priority: P1) — AC3, AC4, AC5, AC6

**Goal**: `todos.owner` is set by the server from `req.user` on create, never changes, and gets a migration. `todos` access is limited to the owner. Ownerless rows are visible to no one. Server pages query with the user's identity. REST tests and two-user journeys prove all of this.

**Independent Test**: Users A and B: A adds todos (one with a due date this month). B cannot see or change them in the list, on the calendar (cell + day panel) or through REST, and the reverse holds too. The ownerless seed todo is invisible to both.

### Tests for User Story 3 (write first, must FAIL)

- [X] T029 [P] [US3] Write unit tests in `todo-cal/tests/unit/owner.test.ts` for `relationId` and `resolveOwner` (data-model.md `Todo.owner`): `AC3: relationId returns the id from a number, a string id or a populated { id } object, and null for empty`; `AC3: on create resolveOwner returns the signed-in user id and ignores a client-supplied owner`; `AC3: on create without a user resolveOwner returns undefined`; `AC3: on update resolveOwner keeps the original owner and ignores a client-supplied owner`; `AC3: on update of an ownerless todo resolveOwner keeps it ownerless`. Also cover `ownTodosFindArgs(user)` (see T033): `AC6: list and calendar queries pass the requesting user and overrideAccess: false` (AC3, AC6; FR-010, FR-013)
- [X] T030 [P] [US3] Write unit tests in `todo-cal/tests/unit/access.test.ts` for `src/access/todos.ts` and `src/access/users.ts` (data-model.md `Todo.owner`): `AC4: todos create is allowed only with a user`; `AC4: todos read, update and delete return { owner: { equals: user.id } } for a user and false when signed out`; `AC4: users create is open, and users read, update and delete are limited to the user's own id`; `AC4: users admin access requires a signed-in user`; `AC5: user B's todos constraint never equals user A's id` (the B `Where` is `owner equals B.id` and differs from A's) (AC4, AC5; FR-012, FR-014)
- [X] T031 [P] [US3] Write Playwright REST tests in a `test.describe('F4 todos REST access', …)` block in `todo-cal/tests/e2e/access-api.spec.ts`, using two `newUserContext` users A and B plus `anonRequest`, running in `desktop` and `phone`, per contracts/rest-api.md "Todos". AC3 tests (data-model.md `Todo.owner`): `AC3: a created todo is owned by the signed-in user`; `AC3: a client-supplied owner on create is ignored`; `AC3: owner cannot be changed by PATCH`; `AC3: the ownerless seed todo is not visible to anyone` (read the id from `todo-cal/data/e2e-ownerless.json`; A and B do not get it from `GET /api/todos`, and `GET/PATCH/DELETE /api/todos/<id>` return 404 or 403). AC4 tests: `AC4: signed-out clients cannot create, list or read todos` (create 401/403 with nothing created; list 403 or 0 docs; by-id 401/403/404); `AC4: filtering by another user's owner id returns no todos`; `AC4: depth=1 populates only the requester and never hash or salt`; `AC4: users cannot read, update or delete another user's record` (`GET/PATCH/DELETE /api/users/<B id>` as A → 404/403, and `GET /api/users` returns only A). AC5 tests: `AC5: user B cannot list user A's todos`; `AC5: user B cannot read user A's todo by id` (403/404); `AC5: user B cannot update user A's todo` (403/404, and A sees the title unchanged); `AC5: user B cannot delete user A's todo` (403/404, still present for A); `AC5: bulk PATCH and DELETE by user B leave user A's todos untouched` (AC3, AC4, AC5; FR-010–FR-015). Same file as T015, so write it after T015
- [X] T032 [P] [US3] Write Playwright journeys in a `test.describe('F4 two users', …)` block in the new file `todo-cal/tests/e2e/two-users.spec.ts`, running in `desktop` and `phone` (and `phone-webkit` in CI) with `fixClock` from `helpers/layout.ts`: A (fixture user) and B (`newUserContext`) each add todos through the UI, some with due dates in the fixed current month. `AC6: each user sees only their own todos in the list`; `AC6: each user sees only their own todos on the calendar` (cell counts/labels and the `?day=` day panel); `AC6: the ownerless seed todo appears for neither user`; `AC6: a change by one user does not appear for the other` (A toggles/deletes and B's list is unchanged after reload). Branch on `isPhoneWidth(page)` only where the F3 calendar markup differs (AC6; FR-013, FR-016). Depends on T009

### Implementation for User Story 3

- [X] T033 [P] [US3] Create the pure module `todo-cal/src/lib/owner.ts` (research.md R5, data-model.md `Todo.owner`): `relationId(value)` and `resolveOwner({ operation, userId, originalOwner })` (create → `userId ?? undefined`; update → `relationId(originalOwner)`), plus `ownTodosFindArgs(user)`, which returns `{ collection: 'todos', user, overrideAccess: false }` for the pages to spread into `payload.find`. Make the T029 owner cases pass (AC3, AC6; FR-010, FR-013)
- [X] T034 [P] [US3] Create `todo-cal/src/access/todos.ts` (research.md R6, data-model.md "Todo" › Access): `signedIn` and `ownTodos` (`req.user ? { owner: { equals: req.user.id } } : false`). Make T030 pass (AC4, AC5; FR-012)
- [X] T035 [US3] Update `todo-cal/src/collections/Todos.ts`: add the field `owner` per data-model.md `Todo.owner` (relationship to `users`, single, `index: true`, `required: false`, admin `readOnly` in the sidebar) with field `hooks.beforeValidate` calling `resolveOwner` with `req.user?.id` and `originalDoc?.owner`, and with `validate` returning `Owner is required` when empty. Set `access: { create: signedIn, read: ownTodos, update: ownTodos, delete: ownTodos }` and add `owner` to `admin.defaultColumns` if present (AC3, AC4; FR-009, FR-010, FR-012). Depends on T033, T034
- [X] T036 [US3] Run `pnpm payload migrate:create todos_owner` to create `todo-cal/src/migrations/<timestamp>_todos_owner.ts` and `.json`, and update `todo-cal/src/migrations/index.ts`. Read the generated SQL: it must add nullable `owner_id` with an FK to `users(id)` `ON DELETE set null` and index `todos_owner_idx`, and, if it rebuilds via `__new_todos`, copy every existing column and row without assigning an owner (data-model.md "Migration", `Todo.owner`). Check it on a copy of a DB with F1–F3 todos (`pnpm payload migrate`): the rows remain with `owner_id` NULL (AC3; FR-011). Depends on T035
- [X] T037 [US3] Run `pnpm generate:types` (`todo-cal/src/payload-types.ts` gets `owner?: (number | null) | User` on `Todo`) and `pnpm generate:importmap` (`todo-cal/src/app/(payload)/admin/importMap.js`). Commit T035, T036 and T037 together (AC3; FR-011; AGENTS.md schema rule). Depends on T036
- [X] T038 [US3] Update the queries in `todo-cal/src/app/(frontend)/page.tsx` and `todo-cal/src/app/(frontend)/calendar/page.tsx` to `payload.find({ ...ownTodosFindArgs(user), … })` with the user from `requireUser` (T026/T027). Frontend code must make no `find` call without `user` (`grep -rn "collection: 'todos'" src/app` must show every call going through `ownTodosFindArgs`) (AC4, AC6; FR-013). Depends on T026, T027, T035, T033
- [X] T039 [US3] Create `todo-cal/scripts/seed-ownerless.ts` (research.md R11): with `getPayload({ config })`, call `payload.db.create({ collection: 'todos', data: { title: 'Ownerless seed todo', completed: false, dueDate: <noon local on the 14th of the month fixed by fixClock> } })`, which bypasses hooks/validation to give data-model.md `Todo.owner` = NULL, and write `{ id }` to `todo-cal/data/e2e-ownerless.json` (gitignored via `data/`). In `todo-cal/scripts/e2e-server.sh`, run `pnpm payload run scripts/seed-ownerless.ts` after `pnpm payload migrate` (AC3, AC6; FR-011). Depends on T037
- [X] T040 [P] [US3] Add a Playwright test to the `F4 sign-out and header` block in `todo-cal/tests/e2e/auth.spec.ts`, running in `desktop` and `phone`: `AC1: a list action after the session ends shows the session-ended message` (sign in, load `/`, clear the `payload-token` cookie with `context.clearCookies()`, click add → `Your session has ended. Please sign in again.` and a `Sign in` link with `href` `/sign-in?next=/`). Write it before T041 and check it fails (AC1, AC4)
- [X] T041 [US3] Update `todo-cal/src/app/(frontend)/TodoList.tsx` per research.md R10 and contracts/auth-pages-ui.md "Todo list session expiry": a 401/403 from add/toggle/delete shows `role=alert` `SESSION_EXPIRED` with link `Sign in` → `/sign-in?next=/`, and a 404 keeps the existing "Could not save" path (AC1, AC4; spec edge case "expired session")
- [X] T042 [US3] Make T031, T032 and T040 pass in `desktop` and `phone` (fix the implementation, never the assertions), with F1–F3, US1 and US2 still green (AC3–AC6). Depends on T035–T041

**Checkpoint**: Every F4 unit and e2e test passes in `desktop` and `phone`. A and B are fully isolated, and the ownerless todo is invisible to both.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [ ] T043 [P] Grep for committed secrets and credentials (`git diff master --stat`, `git status`), and confirm no `.env`, `*.db` or `data/e2e-ownerless.json` is staged and no hard-coded test password exists in `todo-cal/tests/` (all generated by `newCredentials`) (FR-018; Constitution IV; AC1–AC6)
- [ ] T044 [P] Review `todo-cal/src/collections/Todos.ts` and `todo-cal/src/collections/Users.ts` against Constitution V: every operation has an explicit `access` entry, no `overrideAccess: true` anywhere in `todo-cal/src/app/`, and the field hooks do not trust client input for data-model.md `Todo.owner` (AC3, AC4)
- [ ] T045 [P] Check manually in `/admin` (`pnpm dev`): a self-registered user sees only their own todos and only their own user record, and the owner is read-only (spec Clarifications; FR-014). Record the result in the PR notes (AC4)
- [ ] T046 Run the quickstart.md "Manual scenarios" 1–8 against `pnpm dev` and fix any gap (AC1–AC6)
- [ ] T047 Confirm that every AC has at least one unit test and one Playwright test with the matching `ACn:` title: `grep -rn "AC[1-6]:" todo-cal/tests/unit todo-cal/tests/e2e/{auth,access-api,two-users}.spec.ts`. Check against the quickstart.md "Automated tests that prove each AC" table (AC1–AC6; Constitution I/II)
- [ ] T048 Confirm the F1–F3 spec diffs are import-line only: `git diff master -- todo-cal/tests/e2e/{todos,calendar,layout,journey,smoke}.spec.ts` shows only the `import` lines changed (FR-017; Constitution II)
- [ ] T049 Run `scripts/checks.sh` from the repo root (install, typecheck, lint, unit, e2e in `desktop` and `phone`, secrets) and, if available, `PW_WEBKIT=1 pnpm test:e2e` in `todo-cal/`. Everything must pass (AC1–AC6)
- [ ] T050 Write the commit message(s)/PR notes, listing **for the human owner**: risk tier high (do not auto-merge), 7-day sessions, `/admin` open to self-registered accounts, the unknown-email timing residual (research R3), the `COOKIE_SECURE` opt-out, and the migration `todos_owner` (ownerless rows kept) (AC1, AC3, AC4)

---

## Dependencies & Execution Order

### Phase dependencies

- **Setup (Phase 1)** → **Foundational (Phase 2)** → **US1 (Phase 3)** → **US2 (Phase 4)** → **US3 (Phase 5)** → **Polish (Phase 6)**.
- US2 needs US1's pages (sign-in is the redirect target) and `session.ts` (T017).
- US3 can start its unit tests and pure modules (T029, T030, T033, T034) in parallel with US1/US2. T038 needs US2's `requireUser` calls (T026/T027). T032 needs the fixture (T009) and the sign-in UI only through the fixture.
- Within each story: tests first (must FAIL) → pure modules → collections/migration → pages/components → make tests pass.

### Key task chains

- T002 → T003 → T006 → T010 (fixture switch-over needs open sign-up)
- T008 → T009 → T010
- T016 → T018 → T019 → T020 → T028
- T033 + T034 → T035 → T036 → T037 → T039 → T042 (schema chain; T035–T037 in one commit)
- T026/T027 → T038

### User story dependencies

- **US1 (AC1)**: needs Phase 2 only. It is the MVP.
- **US2 (AC2)**: needs US1 (sign-in page and actions).
- **US3 (AC3–AC6)**: needs Phase 2. T038 needs US2's gated pages. It is otherwise independent of the US1 UI.

## Parallel Examples

### Phase 2

```text
T002 authMessages.ts   |  T004 errorShape.ts  |  T005 access/users.ts  |  T008 helpers/auth.ts
```

### User Story 1

```text
T011 authForm.test.ts  |  T012 authMessages.test.ts  |  T013 auth.spec.ts  |  T015 access-api.spec.ts (users)
then T017 session.ts in parallel with T016
```

### User Story 2

```text
T023 authForm.test.ts (safeNextPath)  |  T024 auth.spec.ts (gating)
then T026 page.tsx  |  T027 calendar/page.tsx
```

### User Story 3

```text
T029 owner.test.ts  |  T030 access.test.ts  |  T031 access-api.spec.ts (todos)  |  T032 two-users.spec.ts  |  T040 auth.spec.ts (expiry)
then T033 owner.ts  |  T034 access/todos.ts
```

## Implementation Strategy

### MVP first (US1)

1. Phase 1 + Phase 2: open sign-up, add the signed-in fixture, and keep F1–F3 green.
2. Phase 3: sign-up/sign-in/sign-out with uniform errors. **Stop and validate** T011–T015.

### Incremental delivery

1. + US2: gate `/` and `/calendar`. Validate T023/T024.
2. + US3: owner field + migration + access + per-user queries. Validate T029–T032 and T040.
3. Polish: secrets, access review, `/admin` check, `scripts/checks.sh`, notes for the human owner.

Do not open the PR until US3 is complete: US1+US2 without US3 would gate the pages while the REST API still exposes everyone's todos.

## AC → task coverage

| AC | Unit tests | Playwright (desktop + phone) | Implementation |
|---|---|---|---|
| AC1 | T011, T012 | T013, T014, T015, T040 | T002, T003, T006, T016–T022, T041 |
| AC2 | T023 | T014, T024 | T017, T025–T028 |
| AC3 | T029 | T031 (AC3 tests) | T035, T033, T036, T037, T039 |
| AC4 | T030 | T031 (AC4 tests), T014 | T005, T006, T035, T034, T038 |
| AC5 | T030 (AC5 case) | T031 (AC5 tests) | T035, T034 |
| AC6 | T029 (AC6 case) | T032 | T033, T038, T039 |
| Migration | — | `pnpm payload migrate` in every e2e start | T036, T037 |
