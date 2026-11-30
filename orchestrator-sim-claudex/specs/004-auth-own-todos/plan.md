# Sign-in and own todos Implementation Plan

**Goal:** People sign up and sign in with Payload `users` accounts on the app's own pages, `/` and `/calendar` require sign-in, and every todo belongs to the user who created it, who is the only one who can see or change it (pages, REST and GraphQL).

**Architecture:** The frontend talks to Payload's own auth REST endpoints (`POST /api/users`, `/api/users/login`, `/api/users/logout`), so Payload sets and clears the HTTP-only `payload-token` cookie and its server-side sessions (`useSessions` is on by default in 3.94.2). Server pages call one helper, `requireUser()` (`payload.auth({ headers })`), before reading any data, and pass that `user` with `overrideAccess: false` to every `payload.find`. Ownership is enforced in collection `access` (`owner equals user.id`) plus a `beforeChange` hook that sets `owner` from `req.user` on create. Users get self-only access, `admin: () => false`, `unlock: () => false`, a `beforeOperation` hook that refuses forgot/reset password and applies the email and password rules, and an `afterError` hook that turns every sign-in failure (including a locked account) into the same 401 body.

**Tech Stack:** Next.js 16 (TypeScript), Payload CMS 3.94.2, SQLite (`@payloadcms/db-sqlite`), pnpm, Vitest (`tests/int/**/*.int.spec.ts`, jsdom, one shared SQLite file), Playwright (`tests/e2e/*.e2e.spec.ts`, 4 projects: desktop and phone on Chromium and WebKit, one worker, production build).

**Spec:** `specs/004-auth-own-todos/spec.md`. Its Clarifications (D24-D27) apply, and `decisions.md` wins wherever it exists and disagrees with the spec. App folder: `todo-cal/`. Run every command from `todo-cal/` after `set -a; . ./.env; set +a`.

## Global Constraints

- Accounts are the existing Payload `users` collection (`auth: true`). No new user type, no roles, no profile fields. (Assumptions)
- Page paths: sign-in is `/sign-in` and sign-up is `/sign-up`. After a successful sign-in or sign-up the user always goes to `/`, with no return-to parameter. A signed-in visitor to `/sign-in` or `/sign-up` is redirected to `/`. (FR-015)
- Exact copy (exported from `src/lib/credentials.ts`):
  - `SIGN_IN_ERROR = 'Email or password is incorrect'`
  - `DUPLICATE_EMAIL_ERROR = 'An account with this email already exists.'`
  - `EMAIL_ERROR = 'Enter a valid email address.'`
  - `PASSWORD_LENGTH_ERROR = 'Password must be at least 8 characters.'`
  - `PASSWORD_BLANK_ERROR = 'Password cannot be only spaces.'`
  - `MISSING_CREDENTIALS_ERROR = 'Enter your email and password.'`
  - `SIGN_IN_FAILED = 'Could not sign in. Try again.'`
  - `SIGN_UP_FAILED = 'Could not create the account. Try again.'`
  - `SIGN_OUT_FAILED = 'Could not sign out. Try again.'`
- UI names: headings `Sign in` and `Sign up`; fields labelled `Email` and `Password`; submit buttons `Sign in` and `Sign up`; the sign-in page links to sign-up with the link `Sign up`, and the sign-up page links back with `Sign in`; `/` and `/calendar` both show a `Sign out` button.
- Password: at least 8 characters, counted as Unicode code points (`Array.from(value).length`), and not whitespace-only. The password is never trimmed, logged or echoed. (FR-013)
- Email: trimmed and lower-cased before sign-up, sign-in and the duplicate check, so `A@Example.com ` equals `a@example.com`. (FR-014)
- Lockout: `maxLoginAttempts: 5` and `lockTime: 600_000` ms. The responses for a wrong password, an unknown email and a locked account must be identical: status 401 and body `{ errors: [{ message: SIGN_IN_ERROR }] }`. (FR-017, D25)
- Users access: `read`, `update` and `delete` are allowed only where `id` equals `req.user.id`, and are `false` when signed out. `create` is always allowed (open sign-up). `unlock` and `admin` are always `false`. The forgot-password and reset-password operations are refused with 403. (FR-016, FR-018, D24, D27)
- Todos: an `owner` relationship to `users`. It is nullable in storage (no `required: true`, no NOT NULL) and has an index. On create the server always sets it from `req.user`. Field access `create` and `update` both return `false`, so a value the client sends is dropped. `read`, `update` and `delete` access return `{ owner: { equals: user.id } }`, or `false` when signed out. `create` access is `Boolean(req.user)`. Legacy rows keep `owner_id` NULL and are never deleted. (FR-007 to FR-010, D26)
- Pages: never pass `overrideAccess: true`. Every `payload.find` for a user request passes `user` and `overrideAccess: false`. (Constitution IV)
- Migration: one migration, `todo_owner`, in `todo-cal/src/migrations`. It must apply cleanly both to an empty database and to one that already holds F1/F2 todos. `push` stays off. (FR-007)
- Existing F1/F2 behaviour (add, toggle, delete, due dates, calendar navigation) stays the same, scoped to the signed-in user. Existing tests are updated only to sign in and to seed with an owner, never weakened.
- Out of scope: password reset email, OAuth, email verification, roles, account deletion UI, sharing, any tool to claim legacy todos.
- Tests come first. E2E tests use role or label locators and run on all four Playwright projects. Never use skip or `.only`, and never weaken a test. Never commit `.env`, `*.db`, `.next` or `test-results`. Don't run `pnpm install` or `pnpm add`, don't use the network, and don't change `harness/`.

## Review Focus

1. **Back button or bfcache after sign-out.** After signing out, going back to `/` or `/calendar` (WebKit restores pages from bfcache) must not show todo titles; the page reloads and lands on `/sign-in`. Covered in Task 3.
2. **Sign-out in another tab.** If a user signs out in one tab, then adds, toggles or deletes in a second tab that loaded earlier, the action is refused by the server and that tab goes to `/sign-in`, not a silent failure or a stale list. The old token sent as `Authorization: JWT <token>` after logout is also refused. Covered in Tasks 4 and 5.
3. **Probing and bulk operations.** Update or delete of another user's id and of a non-existent id must return the same status and body. A bulk `PATCH` or `DELETE /api/todos?where[title][exists]=true` touches only the requester's todos. `where[owner][exists]=false` (and `where[owner][equals]=<A's id>` sent by B) returns nothing. Covered in Task 4.
4. **Email case, spaces and markup.** ` Alice@Example.COM ` signs up and then signs in as `alice@example.com`, and a duplicate in any case or spacing is rejected. `<b>x</b>@example.com` shows `Enter a valid email address.` as text, with no `<b>` element rendered. Covered in Tasks 1, 2 and 3.
5. **Owner takeover.** `POST /api/todos` with `owner: <B's id>` from A, `PATCH` with `owner` on one's own todo, and `owner: null` all leave the owner as the creator. A todo whose owner account is deleted becomes ownerless and invisible, never visible to someone else. Covered in Task 4.

---

### Task 1: Email and password rules and copy (unit)

Serves AC1; FR-003, FR-004, FR-013 and FR-014.

**Files:**
- Create: `todo-cal/src/lib/credentials.ts`
- Test: `todo-cal/tests/int/credentials.int.spec.ts`

**Interfaces:**
- Produces:
  - The copy constants listed in Global Constraints, and `export const MIN_PASSWORD_LENGTH = 8`.
  - `export type CredentialResult = { ok: true; value: string } | { ok: false; error: string }`
  - `export function normalizeEmail(value: string): string`: trims, then lower-cases.
  - `export function validateEmail(value: unknown): CredentialResult`. Non-strings and empty values fail with `EMAIL_ERROR`. Otherwise it normalizes and requires a match of `/^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$/` and length ≤ 254, and its `value` is the normalized email.
  - `export function validatePassword(value: unknown): CredentialResult`. It fails with `PASSWORD_LENGTH_ERROR` for a non-string or fewer than 8 code points, and with `PASSWORD_BLANK_ERROR` for a whitespace-only value of 8 or more characters. Its `value` is the input, unchanged.

- [x] **Step 1: Write the failing test.** In `credentials.int.spec.ts`, assert:
  - `normalizeEmail(' Alice@Example.COM ')` gives `'alice@example.com'`.
  - `validateEmail(' A@Example.com ')` gives `{ ok: true, value: 'a@example.com' }`.
  - `validateEmail` returns `{ ok: false, error: 'Enter a valid email address.' }` for each of `''`, `'   '`, `'not-an-email'`, `'a@b'`, `'a b@example.com'`, `'<b>x</b>@example.com'`, `undefined`, `42`, and `'a'.repeat(250) + '@example.com'`.
  - `validatePassword('12345678')` gives `{ ok: true, value: '12345678' }`, and `validatePassword(' pass word ')` keeps its spaces in `value`.
  - `validatePassword('1234567')`, `''` and `undefined` fail with `'Password must be at least 8 characters.'`.
  - `validatePassword('😀'.repeat(7))` fails and `validatePassword('😀'.repeat(8))` passes.
  - `validatePassword('        ')` fails with `'Password cannot be only spaces.'`.
  - `SIGN_IN_ERROR === 'Email or password is incorrect'`.
- [x] **Step 2: Run** `pnpm test:unit tests/int/credentials.int.spec.ts`. Expected: FAIL (module not found).
- [x] **Step 3: Implement** `src/lib/credentials.ts` per the Interfaces block.
- [x] **Step 4: Run** `pnpm test:unit tests/int/credentials.int.spec.ts`. Expected: PASS.
- [x] **Step 5: Mark this task's boxes `- [x]` and commit:** `git add todo-cal/src/lib todo-cal/tests/int && git commit -m "feat(auth): email and password rules"`

### Task 2: Lock down the `users` collection

Serves AC1; FR-003, FR-004, FR-013, FR-014 and FR-016 to FR-018 (D24, D25, D27).

**Files:**
- Modify: `todo-cal/src/collections/Users.ts`
- Create: `todo-cal/src/collections/usersHooks.ts`, `todo-cal/tests/helpers/accounts.ts`, `todo-cal/tests/int/users.int.spec.ts`, `todo-cal/tests/e2e/api-users.e2e.spec.ts`

**Interfaces:**
- Consumes: `normalizeEmail`, `validateEmail`, `validatePassword` and the copy constants (Task 1).
- Produces:
  - In `usersHooks.ts`:
    - `export const usersBeforeOperation: CollectionBeforeOperationHook`. For `forgotPassword` and `resetPassword` it throws `new Forbidden(req.t)`. For `create` it validates `args.data.email` and `args.data.password`, writes back the normalized email, and when `req.payload.count({ collection: 'users', where: { email: { equals: normalized } }, overrideAccess: true, req })` is above 0 it throws `ValidationError` at path `email` with `DUPLICATE_EMAIL_ERROR`. For `update`, when `args.data.email` or `args.data.password` is present, it applies the same rules (no duplicate check; the unique index covers it). On a rule failure it throws `new ValidationError({ collection: 'users', errors: [{ path, message }] })`. In every other case it returns `args`.
    - `export const usersAfterError: CollectionAfterErrorHook`. For an error named `AuthenticationError` or `LockedAuth` it returns `{ status: 401, response: { errors: [{ message: SIGN_IN_ERROR }] } }`. For a `ValidationError` whose `data.errors` includes path `email` or `password` it returns `{ response: { errors: [{ name, message, data: { errors: <those field errors> } }] } }`, the same shape as the Todos hook. Otherwise it returns `undefined`.
  - `Users` config: `auth: { maxLoginAttempts: 5, lockTime: 600_000 }`; `access: { admin: () => false, unlock: () => false, create: () => true, read/update/delete: ownAccount }`, where `ownAccount = ({ req: { user } }) => (user ? { id: { equals: user.id } } : false)`; `hooks: { beforeOperation: [usersBeforeOperation], afterError: [usersAfterError] }`.
  - `tests/helpers/accounts.ts` (no Playwright import):
    - `export type TestAccount = { email: string; password: string }`
    - `export const userA: TestAccount = { email: 'alice@example.com', password: 'alice-password-1' }` and `userB: TestAccount = { email: 'bob@example.com', password: 'bob-password-1' }`
    - `export async function resetAccounts(): Promise<void>`: deletes all todos, then all users, through the local API with access overridden.
    - `export async function createAccount(account: TestAccount): Promise<User>`

- [x] **Step 1: Write the failing unit test.** In `users.int.spec.ts`, call `resetAccounts()` in `beforeEach` and create A and B with `createAccount`. Assert:
  - `payload.find({ collection: 'users', user: B, overrideAccess: false })` returns exactly B's id.
  - `findByID` for A's id as B rejects (NotFound).
  - `update` and `delete` of A's id as B reject, and A is unchanged afterwards (email still `alice@example.com`).
  - B can update their own record's password to `'bob-password-2'` and then `payload.login` with it succeeds.
  - `find` with no user and `overrideAccess: false` rejects.
  - `create` with `overrideAccess: false` and no user succeeds for `{ email: ' Carol@Example.COM ', password: 'carol-password-1' }` and stores `'carol@example.com'`.
  - `create` with `' ALICE@example.com '` rejects with a message containing `DUPLICATE_EMAIL_ERROR`, and the count for `alice@example.com` stays 1.
  - `create` with password `'short'` rejects with `PASSWORD_LENGTH_ERROR`, and nothing is created.
  - `payload.forgotPassword({ collection: 'users', data: { email: userA.email }, overrideAccess: false })` rejects with status 403.
  - `Users.access.admin({ req: { user: A } })` is `false`, and `Users.auth` has `maxLoginAttempts: 5` and `lockTime: 600000`.
  - `usersAfterError` returns deep-equal results for `new AuthenticationError()` and `new LockedAuth()`, namely `{ status: 401, response: { errors: [{ message: 'Email or password is incorrect' }] } }`, and `undefined` for `new Forbidden()`.
- [x] **Step 2: Write the failing REST test.** In `api-users.e2e.spec.ts`, call `resetAccounts()` and create A and B in `beforeEach`. Each user gets its own `request.newContext({ baseURL })` that posts `/api/users/login`; dispose every context in `afterEach`. Assert:
  1. B `GET /api/users` returns status 200 and `docs` holding exactly B's id.
  2. B `GET /api/users/<A.id>` returns a status in `[403, 404]`.
  3. B `PATCH /api/users/<A.id>` with `{ email: 'stolen@example.com' }` returns a status in `[403, 404]`, and A can still log in with `userA`.
  4. B `DELETE /api/users/<A.id>` returns a status in `[403, 404]`, and A still exists (checked through the local API).
  5. A signed-out `GET /api/users` returns 403.
  6. A signed-out `POST /api/users` with `{ email: 'dora@example.com', password: 'dora-password-1' }` returns 201.
  7. `POST /api/users` with `' BOB@example.com '` returns 400, and the body's `errors[0].data.errors` contains `{ path: 'email', message: DUPLICATE_EMAIL_ERROR }`.
  8. `POST /api/users` with password `'short'` returns 400 with path `password` and `PASSWORD_LENGTH_ERROR`.
  9. `POST /api/users/forgot-password` returns 403 for both `alice@example.com` and `nobody@example.com`.
  10. `POST /api/users/reset-password` with `{ token: 'x', password: 'new-password-1' }` returns 403.
  11. B `POST /api/users/unlock` with `{ email: userA.email }` returns 403.
  12. Login with A's wrong password and login with `nobody@example.com` both return 401, and the two JSON bodies are deep-equal with `errors[0].message === 'Email or password is incorrect'`. Then log in 5 times with a wrong password for a fresh account `carol@example.com`, and the 6th attempt with the correct password returns 401 with a body deep-equal to the unknown-email body and no `set-cookie` header.
  13. Login with `' ALICE@Example.com '` and A's password returns 200.
- [x] **Step 3: Run** `pnpm test:unit tests/int/users.int.spec.ts`, then `pnpm build && pnpm test:e2e tests/e2e/api-users.e2e.spec.ts`. Expected: FAIL (open access, Payload's own error messages, forgot-password not refused).
- [x] **Step 4: Implement** `usersHooks.ts` and the `Users.ts` changes per the Interfaces block. No schema change: the lockout fields already exist.
- [x] **Step 5: Run** `pnpm typecheck && pnpm test:unit && pnpm build && pnpm test:e2e tests/e2e/api-users.e2e.spec.ts`. Expected: PASS at all four projects.
- [x] **Step 6: Mark this task's boxes `- [x]` and commit:** `git add todo-cal/src todo-cal/tests && git commit -m "feat(auth): self-only user access, generic sign-in errors, admin closed"`

### Task 3: Sign-up, sign-in and sign-out pages; `/` and `/calendar` require sign-in

Serves AC1 and AC2; FR-001 to FR-006, FR-013 to FR-015 and FR-018; Review Focus 1 and 4.

**Files:**
- Create: `todo-cal/src/lib/session.ts`, `todo-cal/src/app/(frontend)/AuthForm.tsx` (client), `todo-cal/src/app/(frontend)/SignOutButton.tsx` (client), `todo-cal/src/app/(frontend)/sign-in/page.tsx`, `todo-cal/src/app/(frontend)/sign-up/page.tsx`, `todo-cal/tests/helpers/signIn.ts`, `todo-cal/tests/e2e/auth.e2e.spec.ts`
- Modify: `todo-cal/src/app/(frontend)/page.tsx`, `todo-cal/src/app/(frontend)/calendar/page.tsx`, `todo-cal/src/app/(frontend)/calendar/CalendarView.tsx`, `todo-cal/src/app/(frontend)/styles.css`, every existing `todo-cal/tests/e2e/*.e2e.spec.ts` (sign in before use)

**Interfaces:**
- Consumes: the Task 1 validators and copy; the Task 2 `accounts.ts` helpers and `usersAfterError` (a 401 always carries `SIGN_IN_ERROR`).
- Produces:
  - `src/lib/session.ts`:
    - `export async function getSignedInUser(): Promise<User | null>`, using `payload.auth({ headers: await headers() })`.
    - `export async function requireUser(): Promise<User>`, which calls `redirect('/sign-in')` when there is no user.
  - `sign-in/page.tsx` and `sign-up/page.tsx`: they `await connection()`, call `redirect('/')` when `getSignedInUser()` returns a user, and otherwise render `<h1>` `Sign in` or `Sign up` and then `<AuthForm mode="sign-in" | "sign-up" />`.
  - `AuthForm({ mode }: { mode: 'sign-in' | 'sign-up' })`:
    - A form with `noValidate`. `Email` uses `type="email"` and `autoComplete="email"`. `Password` uses `type="password"` with `autoComplete` set to `current-password` or `new-password`. Each field's error is a `<p role="alert" id="…-error">` tied to its input by `aria-describedby` and `aria-invalid`. A form-level error is a `<p role="alert">` above the button. The root sets `data-hydrated="true"` after mount.
    - Sign-in: empty email or password shows `MISSING_CREDENTIALS_ERROR` and nothing is sent. Otherwise it sends `POST /api/users/login` with `{ email, password }`. On 200 it calls `window.location.replace('/')`. On 401 it shows `SIGN_IN_ERROR`. Any other response or a network error shows `SIGN_IN_FAILED`.
    - Sign-up: `validateEmail` and `validatePassword` run first, and a failure shows on its field without sending. Otherwise it sends `POST /api/users`. On 400 it shows each `data.errors` message on its `email` or `password` field, falling back to `SIGN_UP_FAILED`. On 201 it sends `POST /api/users/login` and then calls `window.location.replace('/')`; if that login is not OK it calls `window.location.replace('/sign-in')`.
    - While a submit is in flight the button is disabled and a second submit is ignored.
    - Links: `Sign up` → `/sign-up` on the sign-in page, and `Sign in` → `/sign-in` on the sign-up page.
  - `SignOutButton()`: `<button type="button">Sign out</button>`. Clicking it sends `POST /api/users/logout`. On any HTTP response it calls `window.location.replace('/sign-in')`; a thrown fetch shows `SIGN_OUT_FAILED` in `role="alert"`. On mount it adds a `pageshow` listener that calls `window.location.reload()` when `event.persisted` is true.
  - `page.tsx` and `calendar/page.tsx` call `const user = await requireUser()` right after `await connection()`, before parsing params or reading todos. `CalendarView` renders `<SignOutButton />` in its `page-links` in both the `ym === null` and the month branches; `page.tsx` renders it next to the `Calendar` link.
  - `tests/helpers/signIn.ts`: `export async function signIn(page: Page, account: TestAccount): Promise<void>`. It sends `page.request.post('/api/users/login', { data: account })` and expects `ok()`. The cookie is shared with the page's context.

- [x] **Step 1: Write the failing e2e test.** In `auth.e2e.spec.ts`, call `resetAccounts()` in `beforeEach`, and use `TITLE = 'Alice private todo'`, added through the UI (fill `Title`, click `Add`). Cover these cases:
  - (a) Signed-out `goto('/')`, `/calendar` and `/calendar?month=2026-12` each end at URL `/sign-in` with heading `Sign in`. `page.request.get('/')` returns a final URL ending `/sign-in` whose text does not contain `TITLE`; seed TITLE first by signing up A in another context and adding it.
  - (b) Signed-out `/sign-in`: click `Sign up`, fill `Email` with `' Alice@Example.COM '` and `Password` with `'alice-password-1'`, then click `Sign up`. Expect URL `/`, heading `Todos`, the text `No todos yet. Add your first one above.`, and a `Sign out` button. Add TITLE. Click `Sign out` and expect URL `/sign-in`. Call `page.goBack()` and expect URL `/sign-in` with `getByText(TITLE)` count 0. `goto('/calendar')` ends at `/sign-in`. Sign in through the form with `alice@example.com` and expect URL `/` with TITLE visible.
  - (c) With A existing, sign up with `'ALICE@example.com'` and expect the alert `An account with this email already exists.` and a local-API count of 1 for that email.
  - (d) Sign up with password `'short'`: the Password input has `aria-invalid="true"` and its described-by text is `Password must be at least 8 characters.`; URL stays `/sign-up` and no user exists. Then sign up with email `'<b>x</b>@example.com'`: the alert reads `Enter a valid email address.` and `page.locator('form b')` count is 0.
  - (e) On `/sign-in`, A's email with a wrong password and `nobody@example.com` both show an alert whose `innerText` equals `Email or password is incorrect`, with URL still `/sign-in`. After 4 more wrong passwords for A (5 in total), A's correct password shows the same alert text.
  - (f) Signed in: `goto('/sign-in')` and `goto('/sign-up')` end at `/`.
  - (g) Signed in: `context.clearCookies()` and a reload end at `/sign-in`. `context.addCookies([{ name: 'payload-token', value: 'garbage', url: baseURL }])` and `goto('/calendar')` end at `/sign-in`.
  - (h) Signed in: `goto('/admin')` ends at a URL matching `/\/admin\/unauthorized/`, and `getByText(TITLE)` count is 0.
- [x] **Step 2: Update the existing e2e files** so each signs in before its first `goto`. In `calendar-nav`, `calendar`, `frontend`, `todos-due-date`, `todos-list-add` and `todos-toggle-delete`, the `beforeEach` (add one to `frontend.e2e.spec.ts`) first does `await resetAccounts(); await createAccount(userA); await signIn(page, userA)`, keeping the existing `resetTodos` and clock calls. Change nothing else in those files.
- [x] **Step 3: Run** `pnpm build && pnpm test:e2e tests/e2e/auth.e2e.spec.ts`. Expected: FAIL (`/sign-in` is a 404 and `/` is not guarded).
- [x] **Step 4: Implement** `session.ts`, `AuthForm.tsx`, `SignOutButton.tsx` and both pages, and add `requireUser()` to `page.tsx` and `calendar/page.tsx`, per the Interfaces block. Add CSS for the auth form so it fits phone width: full-width inputs, and error text under each field.
- [x] **Step 5: Run** `pnpm typecheck && pnpm lint && pnpm test:unit && pnpm build && pnpm test:e2e`. Expected: PASS at all four projects, including every pre-existing e2e file.
- [x] **Step 6: Mark this task's boxes `- [x]` and commit:** `git add todo-cal/src todo-cal/tests && git commit -m "feat(auth): sign-up, sign-in, sign-out pages and guarded todo pages"`

### Task 4: Todo `owner`, owner-only access, and the migration

Serves AC3, AC4 and AC5; FR-007 to FR-011; Review Focus 2, 3 and 5.

**Files:**
- Modify: `todo-cal/src/collections/Todos.ts`, `todo-cal/src/migrations/index.ts` (generated), `todo-cal/src/payload-types.ts` (regenerated), `todo-cal/src/app/(frontend)/page.tsx` and `calendar/page.tsx` (pass `user`), `todo-cal/tests/helpers/seedTodos.ts`, `todo-cal/tests/int/todos.int.spec.ts` and `todosDueDate.int.spec.ts` (pass `user` to every `overrideAccess: false` call), every e2e file that calls `seedTodos`
- Create: `todo-cal/src/migrations/<timestamp>_todo_owner.ts` and `.json` (generated), `todo-cal/tests/int/todosOwner.int.spec.ts`, `todo-cal/tests/int/todoOwnerMigration.int.spec.ts`, `todo-cal/tests/e2e/api-todos.e2e.spec.ts`

**Interfaces:**
- Consumes: `requireUser` (Task 3); `accounts.ts` helpers (Task 2).
- Produces:
  - In `Todos.ts`:
    - `const ownTodos: Access = ({ req: { user } }) => (user ? { owner: { equals: user.id } } : false)`, with `access: { read: ownTodos, update: ownTodos, delete: ownTodos, create: ({ req: { user } }) => Boolean(user) }`.
    - The field `{ name: 'owner', type: 'relationship', relationTo: 'users', index: true, maxDepth: 0, access: { create: () => false, update: () => false }, admin: { readOnly: true } }`.
    - A collection `beforeChange` hook: when `operation === 'create'`, it throws `new Forbidden(req.t)` if `req.user` is missing and otherwise sets `data.owner = req.user.id`.
    - Remove the "Open for now" comment.
  - `Todo.owner?: (number | null) | User` in `payload-types.ts`.
  - `tests/helpers/seedTodos.ts`:
    - `seedTodos(owner: User, items: { title: string; completed?: boolean; dueDate?: string }[]): Promise<void>` creates with `user: owner` and `overrideAccess: false`.
    - `seedLegacyTodos(items: { title: string; dueDate?: string }[]): Promise<void>` creates each with `user` set to the account `legacy@example.com` / `legacy-password-1` (created with `createAccount` when absent), then calls `payload.update({ collection: 'todos', id, data: { owner: null } })` with access overridden, so `owner_id` is NULL.
  - Pages: `payload.find({ ..., user, overrideAccess: false })`.

- [x] **Step 1: Write the failing unit test.** In `todosOwner.int.spec.ts`, call `resetAccounts()` and create A and B. Assert, with `overrideAccess: false` throughout:
  - A's create with `data: { title: 'A1', owner: B.id }` stores `owner` equal to A.id.
  - A's update of A1 with `{ owner: B.id }`, and again with `{ owner: null }`, leaves the owner as A.id.
  - B's `find` returns no A todos.
  - B's `findByID` of A1 rejects with status 404, the same as `findByID` of id `999999`.
  - B's `update` and `delete` by A1's id reject with 404, and A1 is unchanged (`completed: false`, still present).
  - B's bulk `update({ where: { title: { exists: true } }, data: { completed: true } })` changes 0 docs, and A1 stays incomplete; B's bulk `delete` with the same `where` leaves A1.
  - A create with no user rejects (403).
  - `find` with no user rejects.
  - A legacy todo from `seedLegacyTodos([{ title: 'Legacy', dueDate: '2026-12-05' }])` is absent from A's `find`, from A's `find` with `where: { owner: { exists: false } }`, and from A's `find` with `where: { dueDate: { equals: '2026-12-05' } }`, yet `payload.count` with access overridden still includes it.
  - After `payload.delete` of user B (access overridden), B's former todo has `owner` null and is absent from both A's and B's finds.
- [x] **Step 2: Write the failing migration test.** In `todoOwnerMigration.int.spec.ts`, take `const m = migrations.find((x) => x.name.endsWith('_todo_owner'))` from `@/migrations`, with `db = payload.db.drizzle`. Then:
  1. Insert a legacy row with `INSERT INTO todos (title, completed, updated_at, created_at) VALUES ('F2 row', 0, <iso>, <iso>)`.
  2. Run `m.down({ db, payload, req })`. `PRAGMA table_info(todos)` has no `owner_id`, and the row still exists.
  3. Run `m.up({ db, payload, req })`. `owner_id` exists with `notnull = 0`, `PRAGMA index_list(todos)` includes an index on `owner_id`, and the row is still there with `owner_id` NULL.
  4. Delete the row.
- [x] **Step 3: Write the failing REST test.** In `api-todos.e2e.spec.ts`, call `resetAccounts()` and create A and B, each with their own `request.newContext({ baseURL })` signed in through `/api/users/login`. A creates `A1` through `POST /api/todos` with `{ title: 'A1', dueDate: '2026-12-05', owner: B.id }`; the response's `doc.owner` equals A.id. Assert:
  1. B `GET /api/todos` returns 200 with `docs` holding no `A1`, and B `GET /api/todos?where[owner][equals]=<A.id>` and `?where[owner][exists]=false` both return 0 docs.
  2. B `GET /api/todos/<A1.id>` returns 404.
  3. B `PATCH /api/todos/<A1.id>` with `{ completed: true }` returns a status and JSON body equal to B `PATCH /api/todos/999999`, and that status is in `[403, 404]`.
  4. B `DELETE /api/todos/<A1.id>` returns a status in `[403, 404]`.
  5. B `PATCH /api/todos?where[title][exists]=true` with `{ completed: true }` and `DELETE /api/todos?where[title][exists]=true` leave A1 untouched.
  6. A `GET /api/todos/<A1.id>` afterwards returns `completed: false`, the same title, and `owner` equal to A.id.
  7. A `PATCH /api/todos/<A1.id>` with `{ owner: B.id }` leaves the owner as A.id.
  8. A signed-out context gets 403 for `POST /api/todos`, `GET /api/todos`, `GET /api/todos/<A1.id>`, `PATCH /api/todos/<A1.id>` and `DELETE /api/todos/<A1.id>`.
  9. A takes the token from A's login body, calls `POST /api/users/logout`, then sends `GET /api/todos` with header `Authorization: JWT <token>` and gets 403.
  10. A legacy todo (`seedLegacyTodos`) is returned to neither A nor B.
- [x] **Step 4: Run** `pnpm test:unit` and `pnpm build && pnpm test:e2e tests/e2e/api-todos.e2e.spec.ts`. Expected: FAIL (no `owner` field, open access, missing migration).
- [x] **Step 5: Implement** the `Todos.ts` changes per the Interfaces block. Then:
  - Run `pnpm payload migrate:create todo_owner` and normalize its indentation like `20261130_090052_due_date.ts`.
  - Confirm `up` adds a nullable `owner_id integer` referencing `users(id)` `ON DELETE set null`, plus its index, and that `down` removes both.
  - Confirm `index.ts` lists the migration, and run `pnpm generate:types`.
  - Change `seedTodos` to the new signatures and update its call sites: e2e tests pass the `User` returned by `createAccount(userA)` in `beforeEach`.
  - Change the pages to pass `user`.
  - Add `user` to every `overrideAccess: false` call in `todos.int.spec.ts` and `todosDueDate.int.spec.ts`, using a user created in `beforeAll` (after `resetAccounts()`).
- [x] **Step 6: Verify against an empty database:** run `DATABASE_URL=file:/tmp/f4-empty.db pnpm migrate` against a new file. Expected: all four migrations apply with no error.
- [x] **Step 7: Run** `pnpm typecheck && pnpm lint && pnpm migrate && pnpm test:unit && pnpm build && pnpm test:e2e`. Expected: PASS at all four projects.
- [x] **Step 8: Mark this task's boxes `- [x]` and commit:** `git add todo-cal/src todo-cal/tests && git commit -m "feat(todos): owner relationship, owner-only access, migration"`

### Task 5: Two-user journeys, legacy todos, and sign-out in another tab

Serves AC3 and AC6; FR-005, FR-009 and FR-012; SC-002, SC-005 and SC-006; Review Focus 2.

**Files:**
- Modify: `todo-cal/src/app/(frontend)/TodoApp.tsx`
- Create: `todo-cal/tests/e2e/own-todos.e2e.spec.ts`

**Interfaces:**
- Consumes: `seedTodos` and `seedLegacyTodos` (Task 4); `signIn`, `resetAccounts`, `createAccount`, `userA` and `userB` (Tasks 2 and 3).
- Produces: in `TodoApp`, a 401 or 403 response to add, toggle or delete calls `window.location.assign('/sign-in')` instead of showing the error message.

- [x] **Step 1: Write the failing e2e test.** In `own-todos.e2e.spec.ts`, call `resetAccounts()` and fix the clock with `page.clock.setFixedTime(new Date(2026, 11, 15, 12))`. Cover these cases:
  - (a) A signs up through the UI at `/sign-up` and adds `Alice list item` with Due date `2026-12-05`. A clicks `Sign out`. B signs up and adds `Bob list item` with `2026-12-05`. On `/`, B sees `Bob list item` but not `Alice list item`. On `/calendar?month=2026-12`, the cell `/^5 December 2026\b/` holds exactly `['Bob list item']`. B signs out and A signs in through the form: the list and the calendar cell each hold only `Alice list item`.
  - (b) A legacy todo from `seedLegacyTodos([{ title: 'Legacy todo', dueDate: '2026-12-05' }])` is absent from `/` and from `/calendar?month=2026-12` for a signed-in A.
  - (c) A in `page` and a second page from the same context both open `/`, and seeded `Shared tab todo` is visible in both. Click `Sign out` in the first page. In the second page, toggle `Shared tab todo`'s checkbox: it ends at URL `/sign-in`. Signing in again as A shows `Shared tab todo` still incomplete.
  - (d) A signed in on `/` with `Alice list item`: `goto('/calendar?month=2026-12')`, click `Sign out`, then `page.goBack()`. Expect URL `/sign-in` and `getByText('Alice list item')` count 0.
- [x] **Step 2: Run** `pnpm build && pnpm test:e2e tests/e2e/own-todos.e2e.spec.ts`. Expected: FAIL on case (c): the second tab shows `Could not update the todo.` and stays on `/`.
- [x] **Step 3: Implement** the 401/403 redirect in `TodoApp.tsx` for add, toggle and delete per the Interfaces block. Every other error keeps its existing message.
- [x] **Step 4: Run** the full suite: `pnpm typecheck && pnpm lint && pnpm migrate && pnpm test:unit && pnpm build && pnpm test:e2e`, then `pnpm exec playwright test --repeat-each=3`. Expected: all PASS at desktop and phone on Chromium and WebKit, with no flakes across the repeats.
- [x] **Step 5: Mark this task's boxes `- [x]` and commit:** `git add todo-cal/src todo-cal/tests && git commit -m "test(todos): two-user journeys, legacy and cross-tab sign-out"`
