# Research: Sign-in with Payload users; per-user todos (F4)

All decisions were checked against the installed Payload **3.94.2** source (`payload/dist/auth/**`, `payload/dist/collections/operations/create.js`, `payload/dist/utilities/routeError.js`, `@payloadcms/next/dist/auth/*`). No open NEEDS CLARIFICATION remains.

## R1. Where sign-in / sign-up / sign-out run: Next.js server actions over the Local API

- **Decision**: The sign-in, sign-up and sign-out forms post to **server actions** in `src/app/(frontend)/(auth)/actions.ts`. Sign-in calls `login({ collection: 'users', config, email, password })` from `@payloadcms/next/auth` (calls `payload.login` and sets the `payload-token` HTTP-only cookie via `setPayloadAuthCookie`). Sign-up calls `payload.create({ collection: 'users', data: { email, password }, overrideAccess: false })` and then the same `login`. Sign-out calls `logout({ config })` from `@payloadcms/next/auth` (removes the server session and deletes the cookie). Forms use `useActionState` so a failure returns `{ error, fields }` without a page reload, and `redirect()` on success.
- **Rationale**: One place maps every Payload error to the spec's messages (R3), so the browser only ever receives the fixed strings; cookie flags come from Payload's own auth config; no new dependency; works without client JS (progressive enhancement). Local API is "server code" per constitution III.
- **Alternatives**: Browser `fetch('/api/users/login')` — works, but the error text comes from Payload and must be re-mapped in the client; lockout text would reach the browser. Custom route handlers — duplicates what `@payloadcms/next/auth` already does.

## R2. Session lifetime and invalidation

- **Decision**: `Users.auth = { tokenExpiration: 604800, maxLoginAttempts: 5, lockTime: 600000, cookies: { sameSite: 'Lax', secure: process.env.NODE_ENV === 'production' && process.env.COOKIE_SECURE !== '0' } }`. `useSessions` stays at its default (`true`; the `users_sessions` table already exists from the init migration).
- **Rationale**: 7 days per clarification. With sessions on, `logout` deletes the session row, so a copied old token is rejected afterwards (US1 scenario 6, "REST requests made with the old browser session are treated as signed out"). `SameSite=Lax` blocks cross-site POST/PATCH/DELETE with the cookie (CSRF). `secure` must be off for the e2e server (`next start` over plain `http://localhost:3100`, where `NODE_ENV=production`), hence the opt-out env var; scripts/e2e-server.sh exports `COOKIE_SECURE=0`. **Simpler alternative used if the builder prefers**: leave `secure` unset (Payload default `false`) and note it for deployment, which is out of scope. Either is acceptable; never `secure: true` unconditionally (breaks e2e).
- **Alternatives**: Payload default 2h — rejected by clarification. JWT-only (`useSessions: false`) — old token would stay valid until expiry.

## R3. Indistinguishable sign-in failures (wrong password, unknown email, locked)

Facts (Payload 3.94.2): unknown email → `AuthenticationError` (401, "The email or password provided is incorrect."); wrong password → increments `loginAttempts`, same `AuthenticationError`; locked (checked **before** the password, so even a correct password fails) → `LockedAuth`, **also 401** but message "This user is locked due to having too many failed login attempts.".

- **Decision**:
  1. The sign-in server action catches *any* error from `login` and returns the single message `Email or password is incorrect.` (constant `SIGN_IN_FAILED` in `src/lib/authMessages.ts`). Same form state, same HTTP status (server actions always 200 for a returned state), no field-level highlighting difference.
  2. Defence in depth for direct REST callers: `Users.hooks.afterError` rewrites `LockedAuth` and `AuthenticationError` responses to `{ errors: [{ message: 'Email or password is incorrect.' }] }` with status 401.
- **Rationale**: FR-004 requires identical message *and* status; Payload already gives identical status, only the text differs.
- **Known residual**: Payload does not hash a password for an unknown email, so response *timing* differs slightly. Not required by AC1; noted for the human reviewer.

## R4. Email normalisation, duplicates and password rules

Facts: Payload's auth `email` base field lowercases and trims in a `beforeChange` hook and validates format (`validations.email`); `payload.login` lowercases/trims too; `registerLocalStrategy` rejects an existing email with a `ValidationError` on path `email` ("A user with the given email is already registered.", 400). Payload's own password check only requires non-empty.

- **Decision**:
  - Server: `Users.hooks.beforeValidate` — when `operation === 'create'`, or `data.password` is present on update, and `typeof password !== 'string' || password.length < 8` → `throw new ValidationError({ collection: 'users', errors: [{ path: 'password', message: PASSWORD_TOO_SHORT }] })`. Also normalise `data.email` (`trim().toLowerCase()`) before validation so `" A@Example.test "` is checked as a duplicate.
  - Pure helpers in `src/lib/authForm.ts`: `normalizeEmail`, `validateEmail` (non-empty, simple `local@domain.tld` regex matching Payload's rule), `validatePassword` (`>= 8`), `validateSignUp`, `validateSignIn` (non-empty email/password only — no length rule on sign-in, so the length rule never hints at anything).
  - The form runs the same helpers client-side for an immediate message; the server action runs them again before calling Payload.
  - Sign-up error mapping: `ValidationError` with path `email` and the "already registered" text → `EMAIL_TAKEN` ("An account with this email already exists."); path `password` → its message; anything else → generic "Could not create the account. Please try again.".
  - Users also gets the same `afterError` ValidationError shape restoration as `Todos` (F1 production-build workaround), merged into the hook from R3.
- **Alternatives**: Overriding the `password` field — not supported cleanly for auth fields; client-only checks — fail FR-005.

## R5. `owner` field: schema-optional, application-required, server-assigned

Facts: create operation order is field `beforeValidate` → collection `beforeValidate` → collection `beforeChange` → field `beforeChange` (validation runs here). `required: true` on a relationship makes the SQLite column `NOT NULL`, which the migration cannot add to a table that has rows without a default.

- **Decision**: In `Todos.fields`:
  ```text
  owner: relationship → users, hasMany false, index true, required false (DB nullable),
    admin: { readOnly: true, position: 'sidebar' },
    hooks.beforeValidate: (operation, req, originalDoc) =>
      create → req.user?.id ?? undefined   (client value ignored)
      update → id of originalDoc.owner     (client value ignored)
    validate: value must be a non-empty id → else 'Owner is required'
  ```
  Logic in pure `src/lib/owner.ts` (`resolveOwner({ operation, userId, originalOwner })`, `relationId(value)`) so Vitest covers it.
- **Rationale**: Ownerless rows survive the migration (AC3 "not visible to anyone"); every create/save after F4 must have an owner; a client cannot choose or change it (FR-010). Since create access already requires a user, `Owner is required` only fires for Local API calls without a user — which the app never makes.
- **Alternatives**: `required: true` + migration backfill — would have to assign owners, contradicting AC3. Field-level `access.create/update: false` — Payload strips the value before hooks in some paths; the hook is simpler to reason about.

## R6. Access control

- **Decision** (`src/access/` with pure functions, unit-tested):
  - `Todos.access`: `create: ({ req }) => Boolean(req.user)`; `read`, `update`, `delete`: `({ req }) => req.user ? { owner: { equals: req.user.id } } : false`.
  - `Users.access`: `create: () => true` (open sign-up); `read`, `update`, `delete`: `({ req }) => req.user ? { id: { equals: req.user.id } } : false`; `admin: ({ req }) => Boolean(req.user)` (any signed-in user may open `/admin`, per clarification).
  - Field-level: none needed (`loginAttempts`, `lockUntil`, `hash`, `salt`, `sessions` are already hidden by Payload).
- **Rationale**: A `Where` result is ANDed into every list/find-by-id/bulk query, so B's list never includes A's todos, find-by-id returns **404**, PATCH/DELETE by id return **404** (Payload's `NotFound` when the constrained lookup misses), bulk `PATCH/DELETE ?where=` touch only own docs, and filtering/sorting by `owner` (including `owner.email`) still runs inside the constraint. `owner equals X` never matches `NULL`, so ownerless todos match no one. Populating `owner` (depth ≥ 1) goes through `Users.read`, which only lets you see yourself; `hash`/`salt` are never returned.
- **Signed-out REST**: create → 403 (`Forbidden`); list → Payload returns **403** for `read: false` on a collection-level list (it throws `Forbidden` when access returns `false`) — both satisfy US3 scenario 5 ("list returns no todos" is met by a 403 with no docs). Tests assert `[401, 403]` for create/by-id and "status 403 or (200 with 0 docs)" for list, so they do not depend on which of the two Payload picks.
- **User self-delete** (clarification): allowed by `delete` above; Payload's relationship field leaves `todos.owner` pointing to a missing id → SQLite FK `ON DELETE SET NULL` (Payload's default for relationship columns) nulls it; either way `owner equals <someone>` never matches → invisible. No cascade hook.

## R7. Gating `/` and `/calendar`

- **Decision**: Helper `src/lib/session.ts` (server-only): `getSessionUser()` → `payload.auth({ headers: await headers() })` returning `user | null`; `requireUser(nextPath)` → `redirect('/sign-in?next=' + encodeURIComponent(nextPath))` when null. `page.tsx` calls `requireUser('/')`; `calendar/page.tsx` builds `nextPath` from `month`/`day` search params (`/calendar?month=…&day=…`). Then both call `payload.find({ …, user, overrideAccess: false })`.
- **Rationale**: Check runs before any query (FR-007) and the query itself is access-checked (FR-013), so even a mistake in the gate leaks nothing. Pages are already `force-dynamic`.
- **Alternatives**: Next 16 `proxy.ts` (middleware) — can only test cookie presence cheaply, not validity; would be an extra layer to keep in sync. Not needed.

## R8. Safe redirect-back (`next` parameter)

- **Decision**: Pure `safeNextPath(raw: unknown): string` in `src/lib/authForm.ts`: returns `raw` only if it is a string that starts with `/`, does not start with `//` or `/\`, contains no `\`, no control characters, and does not start with `/sign-in`, `/sign-up` or `/api`; otherwise `/`. Passed through the forms as a hidden input and re-validated in the server action. Sign-in ↔ sign-up links carry `next` along.
- **Rationale**: FR-008 open-redirect prevention; unit-testable.

## R9. Routes and header

- **Decision**: Pages `/sign-in` and `/sign-up` in route group `src/app/(frontend)/(auth)/`, each a server component that redirects to `/` when `getSessionUser()` returns a user, then renders a client form component (`AuthForm.tsx`, shared, `mode: 'sign-in' | 'sign-up'`). The `(frontend)` layout becomes async: fetches `getSessionUser()` and passes `email | null` to `SiteHeader`. Signed in: Todos/Calendar nav + `span.site-user` (email, `overflow-wrap:anywhere`) + `<form action={signOut}><button>Sign out</button></form>` (≥ 44×44px). Signed out: app name only, plus a "Sign in" link on the sign-up page / "Create account" link on the sign-in page inside the form (not in the header). `NAV_LINKS` stays as is.
- **Rationale**: Spec assumption leaves header choice to planning; hiding nav when signed out avoids links that only redirect. Layout reading cookies is fine because both pages are dynamic.

## R10. Expired session during list actions

- **Decision**: `TodoList` treats `401`/`403` from `POST/PATCH/DELETE /api/todos…` as `SESSION_EXPIRED` = "Your session has ended. Please sign in again." with a link to `/sign-in?next=/`. `404` on PATCH/DELETE keeps the existing "Could not save" path.
- **Rationale**: Spec edge case ("clear message rather than silently failing").

## R11. Test strategy

- **Unit (Vitest)**: `authForm.test.ts` (normalise/validate, `safeNextPath`), `authMessages.test.ts` (error → message mapping, sign-in always one message incl. locked), `access.test.ts` (todos/users access functions with/without user), `owner.test.ts` (`resolveOwner`, `relationId`).
- **E2E fixture** (`tests/e2e/fixtures.ts`): extends Playwright `test` with an auto fixture that, per test, creates a fresh user (`e2e-<project>-<random>@example.test`, random 16-char password, generated at runtime — FR-018) via `context.request.post('/api/users')` + `/api/users/login`, and overrides the `request` fixture with `context.request`, so the API helpers and `page` share one cookie jar. Existing F1–F3 specs change only their import line (`from './fixtures'`), satisfying FR-017. Opt-out fixture option `signedIn: false` for auth specs. `helpers/auth.ts`: `newCredentials()`, `signUpViaApi(request)`, `signInViaUi(page, creds)`, `newUserContext(browser, baseURL)`.
- `clearTodos` keeps its call (`DELETE ?where[id][exists]=true`) — now only deletes the current user's todos, which is exactly what a per-test fresh user needs.
- **New specs**: `auth.spec.ts` (AC1, AC2 UI), `access-api.spec.ts` (AC3, AC4, AC5 REST using two `request.newContext` users + an anonymous context), `two-users.spec.ts` (AC6, two browser contexts, list + calendar + day panel, `page.clock.setFixedTime`). All run in `desktop`, `phone`, and CI `phone-webkit`.
- **Lockout test**: AC1 test signs in 6 times with a wrong password, then with the correct password, asserting the same message each time; uses its own fresh user so lockout does not affect other tests.
- **Ownerless todo test** (AC3): `scripts/e2e-server.sh` runs, after `pnpm payload migrate`, `pnpm payload run scripts/seed-ownerless.ts`. That script calls the **database adapter directly** (`payload.db.create({ collection: 'todos', data: { title: 'Ownerless seed todo', completed: false } })`), which skips hooks and validation, so it creates exactly what a pre-F4 row looks like (`owner_id NULL`). It writes the new id to `data/e2e-ownerless.json` (gitignored with `data/`). The AC3 e2e test reads that id and asserts that a signed-in user does not see the todo in the REST list, on `/` or on `/calendar`, and that `GET/PATCH/DELETE /api/todos/<id>` return 404. The migration itself is proven by `pnpm payload migrate` running in every e2e start on a fresh DB, and by checks.sh's typecheck against regenerated types.
  - Alternatives: inserting via raw SQL with `@libsql/client` (extra dependency/import path); seeding with `overrideAccess` through `payload.create` (blocked by the owner `validate`, which is correct behaviour).
- **Existing `smoke.spec.ts`**: if it opens `/` signed out and expects the app, it now goes through the fixture (signed in) — import change only.
