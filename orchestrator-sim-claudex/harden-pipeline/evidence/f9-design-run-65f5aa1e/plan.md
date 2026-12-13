# Archive my own todos Implementation Plan

> Steps use checkbox (`- [ ]`) syntax for tracking. Executor: Codex through Archon, task by task.

**Goal:** A signed-in user can archive one of their own todos from `/`, which hides it from `/` and `/calendar`, and restore it from a new `/archived` page. Only the owner can do either, through the pages, REST and GraphQL.

**Architecture:** `archived` is a new checkbox field on the existing `todos` collection (default `false`, field-level `create` access `() => false`, server-side boolean-only validation), added by one migration. Archive and restore are plain owner updates (`PATCH /api/todos/:id` with `{ "archived": true|false }`, or GraphQL `updateTodo`), so they inherit the F4 `ownTodos` access rules and the `beforeOperation` 404 hook unchanged. The pages filter on `archived` in their Local API `where` (always with `user` and `overrideAccess: false`); a new server page `/archived` renders a client `ArchivedList` with Restore buttons, and `SiteHeader` gets an `Archived` link.

**Tech Stack:** Next.js 16 (TypeScript), Payload CMS 3.94.2, SQLite (`@payloadcms/db-sqlite`, `push: false`), pnpm, Vitest (`tests/int/**/*.int.spec.ts`, jsdom, one shared SQLite file), Playwright (`tests/e2e/*.e2e.spec.ts`, 4 projects: desktop and phone on Chromium and WebKit, one worker, production build).

**Spec:** `specs/005-archive-own-todos/spec.md` (its Clarification D1 applies) and `specs/005-archive-own-todos/threat-model.md` (abuse cases A1-A17). There is no `decisions.md` for this feature. App folder: `todo-cal/`. Run every command from `todo-cal/` after `set -a; . ./.env; set +a`.

## Global Constraints

- Field: `archived`, type `checkbox`, `defaultValue: false`, on `todos` only. Field access `create: () => false` (a value sent on create is ignored, not rejected); no field-level `update` rule, so the collection's `update: ownTodos` decides. (AC1, FR-001, FR-002, D1)
- `archived` accepts only JSON `true` or `false` on update. Anything else (`"true"`, `"yes"`, `1`, `0`, `null`, `{}`, `[]`, a long string) is a 400 with the field error `ARCHIVED_ERROR = 'Archived must be true or false.'` on path `archived`, and the stored value is unchanged. (H6, A10)
- Migration: one migration named `todo_archived` in `todo-cal/src/migrations`, created with `pnpm payload migrate:create todo_archived`. It applies to an empty database and to one with F1-F4 rows; existing rows read back `archived = 0` (false), never NULL. `push` stays off. (FR-001)
- Archiving or restoring changes only `archived` (and Payload's `updatedAt`): `title`, `completed`, `dueDate`, `owner`, `createdAt` stay identical. (FR-011, SC-004)
- No new access rules, roles or endpoints. `Todos.access`, the `owner` field, the `beforeOperation` 404 hook and `Users.ts` are not changed. A non-owner's or missing id's archive/restore gives REST 404 `Not Found` / a GraphQL error, identical for both. Signed-out gives REST 403 (as F4) / a GraphQL error. (FR-003, FR-004)
- The REST and GraphQL lists of a user's own todos still return archived todos with `archived: true`; only the pages hide them. (Spec Assumptions)
- Pages: every `payload.find` on `todos` in `src/app/(frontend)` passes `user` and `overrideAccess: false`; no `overrideAccess: true` anywhere under `src/app`. `/` and `/calendar` add `archived: { equals: false }`; `/archived` uses `archived: { equals: true }`, sort `['-createdAt', '-id']`, `pagination: false`, after `requireUser()`. (Constitution IV, FR-006 to FR-008)
- UI copy and names (exported from `src/lib/todoArchived.ts` where they are strings in code):
  - Archive button on `/`: visible text `Archive`, accessible name `` `Archive: ${todo.title}` `` (same pattern as `Delete: …`). List page only, not calendar entries.
  - `/archived` heading `Archived`; Restore button visible text `Restore`, accessible name `` `Restore: ${todo.title}` ``.
  - `ARCHIVE_ERROR = 'Could not archive the todo.'`, `RESTORE_ERROR = 'Could not restore the todo.'`, shown in a `role="alert"` paragraph.
  - `NO_ARCHIVED = 'No archived todos.'` (empty state on `/archived`).
  - Main nav (`aria-label="Main"`): links `Todos` (`/`), `Calendar` (`/calendar`), `Archived` (`/archived`, `prefetch={false}`), `aria-current="page"` on the current one. `/archived` also shows the `Sign out` button.
  - A completed todo on `/archived` shows its title with the `todo-title done` class and the text `Completed`; a due date shows as `<time dateTime={dueDate}>Due {dueDate}</time>` (as on `/`).
- Archive has no confirmation dialog. `/archived` offers only Restore (no toggle or delete). Order on `/archived` is newest first, like `/`.
- Session and cross-site choices (recorded here for H4/H5/A12): sessions stay Payload's `payload-token` cookie with `HttpOnly` and `SameSite=Lax` (Payload 3.94.2 defaults; `Users.ts` is not changed) and server-side sessions (`useSessions` on by default), so logout ends the session. CSRF protection is `SameSite=Lax` plus no CORS grant to foreign origins plus no state-changing GET. `Secure` is not set: this repo only runs on `http://localhost` (deployment is out of scope, constitution "Technology"), so the only environment is local development; this is listed in the PR's `cannot_verify`.
- Out of scope: bulk archive UI, auto-archive, sharing, archive timestamps, searching archived todos.
- Tests come first. E2E tests use role or label locators and run on all four Playwright projects (no `@desktop`/`@phone` tag unless a step says so). Never use skip or `.only`, never weaken a test. Never commit `.env`, `*.db`, `.next` or `test-results`. Don't run `pnpm install` or `pnpm add`, don't use the network, don't change `harness/`, `project/` or `todo-cal/tests/acceptance/**` (protected).
- Tests never print `PAYLOAD_SECRET` or a token; they read the secret only as `payload.secret` from `getPayload({ config })`.

## Review Focus

1. **Archived rows leaking through the calendar `where`.** `/calendar` already has a `dueDate` range `where`; adding the archive filter by replacing it (instead of `and: [...]`) would show other months' todos or archived ones. Pinned in Task 2 by a calendar test with an archived and a non-archived todo on the same day.
2. **Stale tab acting on an archived todo.** Tab 1 archives; tab 2 (loaded earlier) toggles, deletes or archives the same todo. Archive again must succeed and remove it from tab 2's list; after reload the todo is where the server says. Pinned in Task 4.
3. **Double click on Archive or Restore.** Two quick clicks send one request and never show an error for the second; the button is disabled while its request is in flight (same `itemRequests` guard as toggle/delete). Pinned in Tasks 2 and 3.
4. **Restore after sign-out in another tab.** Restore on a stale `/archived` tab after signing out elsewhere gets 403 and sends the tab to `/sign-in` (shared `redirectIfSignedOut`), not a silent failure. Pinned in Task 3.
5. **Owner's own list via API with `where[archived]`.** `GET /api/todos?where[archived][equals]=false` and `=true` split the owner's todos exactly, and a create's response already carries `archived: false` so the UI's new item is not mis-filtered. Pinned in Task 1 (int) and H1 (Task 5).

---

## Part 1: Feature

### Task 1: `archived` field, validation and migration (AC1)

Serves: AC1 (FR-001, FR-002, FR-011), and the field-level half of AC2.

**Files:**
- Create: `todo-cal/src/lib/todoArchived.ts`
- Modify: `todo-cal/src/collections/Todos.ts` (fields list; `afterError` hook)
- Create: `todo-cal/src/migrations/<timestamp>_todo_archived.ts` and `.json` (generated), `todo-cal/src/migrations/index.ts` (generated entry)
- Modify: `todo-cal/src/payload-types.ts` (regenerated)
- Test: `todo-cal/tests/int/todosArchived.int.spec.ts`, `todo-cal/tests/int/todoArchivedMigration.int.spec.ts`

**Interfaces:**
- Produces: `validateArchived(value: unknown): true | string` and constants `ARCHIVED_ERROR`, `ARCHIVE_ERROR`, `RESTORE_ERROR`, `NO_ARCHIVED` from `src/lib/todoArchived.ts`; `Todo.archived?: boolean | null` in `payload-types.ts`; REST 400 body for a bad value: `{ errors: [{ name: 'ValidationError', message, data: { errors: [{ path: 'archived', message: ARCHIVED_ERROR }] } }] }`.

- [ ] **Step 1: Write the failing tests** in `tests/int/todosArchived.int.spec.ts` (Local API, `overrideAccess: false`, accounts from `tests/helpers/accounts.ts`, `resetAccounts()` in `beforeEach`):

```ts
it('validateArchived accepts only booleans', () => {
  expect(validateArchived(true)).toBe(true); expect(validateArchived(false)).toBe(true)
  for (const v of ['true', 'yes', 1, 0, null, undefined, {}, [], 'x'.repeat(10_000)])
    expect(validateArchived(v)).toBe(ARCHIVED_ERROR)
})
it('starts new todos not archived and ignores archived on create', async () => {
  // create as alice with data { title: 'A1', archived: true } and with { title: 'A2' }
  // both returned docs and findByID: archived === false
})
it('lets the owner archive and restore without changing other fields', async () => {
  // alice creates { title: 'A1', completed: true, dueDate: '2026-12-05' }; snapshot = pick(doc, title, completed, dueDate, owner, createdAt)
  // update archived:true -> archived true, same snapshot; update archived:true again -> no error, still true
  // update archived:false -> false, same snapshot; again archived:false -> no error
})
it('rejects non-boolean archived values and keeps the stored value', async () => {
  // for each of ['true','yes',1,0,null,{},[],'x'.repeat(10_000)]:
  // payload.update({ id, data: { archived: v }, user: alice }) rejects with { status: 400 }
  // and findByID(...).archived === false
})
it('lists archived and non-archived own todos through where', async () => {
  // alice: A1 archived, A2 not; find where archived equals true -> [A1]; equals false -> [A2]
})
```

`tests/int/todoArchivedMigration.int.spec.ts`, modelled on `tests/int/todoOwnerMigration.int.spec.ts`: find the migration whose name ends with `_todo_archived`; insert a raw F4 row (`title, completed, due_date, owner_id NULL, updated_at, created_at`) ; run `down` → `PRAGMA table_info(todos)` has no `archived` and the row's title/due_date are intact; run `up` (in `finally`) → column `archived` exists with `dflt_value` `false` or `0`, and `SELECT archived FROM todos WHERE id = row.id` is `[{ archived: 0 }]`; delete the row in `finally`.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `pnpm test:unit tests/int/todosArchived.int.spec.ts tests/int/todoArchivedMigration.int.spec.ts`
Expected: FAIL (`Cannot find module '@/lib/todoArchived'`, `Missing todo_archived migration`).

- [ ] **Step 3: Implement `src/lib/todoArchived.ts`** with the four constants from Global Constraints and `validateArchived(value: unknown): true | string` (returns `true` only for `typeof value === 'boolean'`).

- [ ] **Step 4: Add the field to `Todos.ts`** after `dueDate`: `{ name: 'archived', type: 'checkbox', defaultValue: false, access: { create: () => false }, validate: validateArchived }`. In the `afterError` hook, keep the field error for path `archived` the same way it already keeps `dueDate` (select errors whose `path` is `'dueDate'` or `'archived'`).

- [ ] **Step 5: Generate the migration and types**

Run: `pnpm payload migrate:create todo_archived && pnpm migrate && pnpm generate:types`
Expected: a new `src/migrations/*_todo_archived.ts` that adds `archived integer DEFAULT false` to `todos` and drops it in `down`; `index.ts` lists it last; `payload-types.ts` has `archived?: boolean | null` on `Todo` and `archived?: T` in `TodosSelect`; `pnpm migrate` reports the migration applied.

- [ ] **Step 6: Run the tests to verify they pass, plus the existing unit suite**

Run: `pnpm test:unit && pnpm typecheck && pnpm lint`
Expected: all PASS.

- [ ] **Step 7: Commit**

```bash
git add src/lib/todoArchived.ts src/collections/Todos.ts src/migrations src/payload-types.ts tests/int/todosArchived.int.spec.ts tests/int/todoArchivedMigration.int.spec.ts
git commit -m "feat(todos): add archived flag with migration (AC1)"
```

### Task 2: Archive from `/`, hidden on `/` and `/calendar` (AC3, AC4)

Serves: AC3 (FR-006, FR-007, FR-012), AC4, User Story 1.

**Files:**
- Create: `todo-cal/src/app/(frontend)/redirectIfSignedOut.ts` (moved out of `TodoApp.tsx`)
- Modify: `todo-cal/src/app/(frontend)/TodoApp.tsx`, `todo-cal/src/app/(frontend)/page.tsx`, `todo-cal/src/app/(frontend)/calendar/page.tsx`
- Test: `todo-cal/tests/e2e/archive.e2e.spec.ts`

**Interfaces:**
- Consumes: Task 1's field and `ARCHIVE_ERROR`.
- Produces: `redirectIfSignedOut(response: Response): boolean` (401/403 → `window.location.assign('/sign-in')`, returns true); `TodoApp`'s `changeTodo(todo: Todo, action: 'toggle' | 'delete' | 'archive')`.

- [ ] **Step 1: Write the failing tests** in `tests/e2e/archive.e2e.spec.ts` (`resetAccounts()` and `page.clock.setFixedTime(new Date(2026, 11, 15, 12))` in `beforeEach`; seed with `seedTodos`, sign in with `signIn`, calendar via `calendarDayContent` from `tests/helpers/phone.ts`; wait for `[data-hydrated="true"]` before clicking):
  - `archives a todo from the list and hides it from the calendar`: alice has `Keep me` (due `2026-12-05`) and `Archive me` (due `2026-12-05`, completed). Click `getByRole('button', { name: 'Archive: Archive me' })` → `Archive me` has count 0 on `/`, still 0 after `page.reload()`; `Keep me` is still visible with its `Complete: Keep me` checkbox unchecked and `Due 2026-12-05`; on `/calendar?month=2026-12` the 5 December day's `listitem`s are exactly `['Keep me']`.
  - `sends one request for a double click on Archive`: count `PATCH` requests to `/api/todos/<id>` via `page.on('request')`; `dblclick` the Archive button → exactly 1 request, no `role="alert"`, todo gone.
  - `keeps the todo and shows an error when archive fails`: `page.route('**/api/todos/*', r => r.request().method() === 'PATCH' ? r.fulfill({ status: 500, body: '{}' }) : r.continue())`; click Archive → `getByRole('alert')` has text `Could not archive the todo.`, the todo is still listed.

- [ ] **Step 2: Run to verify they fail**

Run: `pnpm build && pnpm test:e2e tests/e2e/archive.e2e.spec.ts`
Expected: FAIL (no button named `Archive: Archive me`).

- [ ] **Step 3: Move `redirectIfSignedOut` to `src/app/(frontend)/redirectIfSignedOut.ts`** and import it in `TodoApp.tsx` (no behaviour change).

- [ ] **Step 4: Add the archive action to `TodoApp.tsx`**: `'archive'` sends `PATCH /api/todos/:id` with `{ archived: true }` under the existing `itemRequests` guard, removes the todo from state on success, sets `ARCHIVE_ERROR` on failure or network error. Render a `<button type="button" aria-label={`Archive: ${todo.title}`} disabled={busy}>Archive</button>` before Delete in each `<li>`.

- [ ] **Step 5: Filter the pages**: `page.tsx` adds `where: { archived: { equals: false } }`; `calendar/page.tsx` changes its `where` to `{ and: [{ dueDate: { greater_than_equal: firstDate, less_than_equal: lastDate } }, { archived: { equals: false } }] }`. Both keep `user` and `overrideAccess: false`.

- [ ] **Step 6: Run to verify they pass, plus the existing suites**

Run: `pnpm test:unit && pnpm build && pnpm test:e2e`
Expected: all PASS on the four projects.

- [ ] **Step 7: Commit**

```bash
git add 'src/app/(frontend)' tests/e2e/archive.e2e.spec.ts
git commit -m "feat(todos): archive from the list; hide archived on list and calendar (AC3)"
```

### Task 3: `/archived` page with Restore, and the nav link (AC3, AC4)

Serves: AC3 (FR-008, FR-009, FR-010, FR-012), AC4, User Story 2.

**Files:**
- Create: `todo-cal/src/app/(frontend)/archived/page.tsx`, `todo-cal/src/app/(frontend)/archived/ArchivedList.tsx`
- Modify: `todo-cal/src/app/(frontend)/SiteHeader.tsx`
- Test: `todo-cal/tests/int/siteHeader.int.spec.ts` (add a case), `todo-cal/tests/int/archivedList.int.spec.ts`, `todo-cal/tests/e2e/archive.e2e.spec.ts` (add tests)

**Interfaces:**
- Consumes: `redirectIfSignedOut` (Task 2); `RESTORE_ERROR`, `NO_ARCHIVED` (Task 1).
- Produces: `ArchivedList({ initialTodos }: { initialTodos: Todo[] })` (client component, sets `data-hydrated="true"` on its root like `TodoApp`); route `/archived`.

- [ ] **Step 1: Write the failing tests**
  - `siteHeader.int.spec.ts`: extend the `test.each` table to three links: rows `['/', 'Todos']`, `['/calendar', 'Calendar']`, `['/archived', 'Archived']`; for each, the `Archived` link's `href` is `/archived`, the active link has `aria-current="page"`, the other two have none.
  - `archivedList.int.spec.ts` (React Testing Library): with `[]` shows text `No archived todos.` and no list; with one completed todo `{ title: 'Done one', completed: true, dueDate: '2026-12-05' }` shows a `listitem` containing `Done one`, `Completed` and `Due 2026-12-05`, and a button named `Restore: Done one`; with `vi.stubGlobal('fetch', …)` resolving `{ ok: true, status: 200, json: () => ({ doc: { …, archived: false } }) }` clicking Restore removes the item and shows `No archived todos.`; resolving `{ ok: false, status: 500 }` keeps the item and shows `role="alert"` `Could not restore the todo.`. (The 403 → `/sign-in` path is pinned by the e2e stale-restore test below.)
  - `archive.e2e.spec.ts`:
    - `restores an archived todo to the list and calendar unchanged`: alice archives `Round trip` (completed, due `2026-12-05`) on `/`; click nav link `Archived` → URL `/archived`, heading `Archived`, link `Archived` has `aria-current="page"`, the item shows `Round trip`; it shows no non-archived todo. Click `Restore: Round trip` → item gone, `No archived todos.` visible, still after reload. On `/`, `Complete: Round trip` is checked and `Due 2026-12-05` shown; on the calendar's 5 December it is listed.
    - `shows the empty archived page`: signed-in user with no archived todos sees `No archived todos.` and a `Sign out` button.
    - `redirects a signed-out visitor away from /archived`: `page.goto('/archived')` → URL ends `/sign-in`, heading `Sign in`.
    - `sends a stale restore to sign-in after signing out elsewhere`: alice opens `/archived` with one archived todo in tab 1; tab 2 (same context) signs out via `Sign out`; tab 1 clicks Restore → URL ends `/sign-in`; the todo is still archived (read with `overrideAccess: true`).
    - `sends one request for a double click on Restore` (same shape as the Archive double-click test).

- [ ] **Step 2: Run to verify they fail**

Run: `pnpm test:unit tests/int/siteHeader.int.spec.ts tests/int/archivedList.int.spec.ts && pnpm build && pnpm test:e2e tests/e2e/archive.e2e.spec.ts`
Expected: FAIL (no `Archived` link; module `archived/ArchivedList` not found; `/archived` 404).

- [ ] **Step 3: Add the `Archived` link to `SiteHeader.tsx`** after `Calendar`: `href="/archived"`, `prefetch={false}`, `aria-current` when `pathname === '/archived'`.

- [ ] **Step 4: Implement `archived/page.tsx`** as a server component like `page.tsx`: `await connection()`, `requireUser()`, `payload.find` with `where: { archived: { equals: true } }`, `sort: ['-createdAt', '-id']`, `pagination: false`, `user`, `overrideAccess: false`; render `<section className="todo-page"><h1>Archived</h1>`, the `session-actions` div with `<SignOutButton />`, and `<ArchivedList initialTodos={docs} />`.

- [ ] **Step 5: Implement `ArchivedList.tsx`**: list as in Global Constraints (title as a text node, never `dangerouslySetInnerHTML`); Restore sends `PATCH /api/todos/:id` with `{ archived: false }` under a per-id in-flight guard (button disabled while busy), calls `redirectIfSignedOut`, removes the item on success, sets `RESTORE_ERROR` on failure or network error; empty state `<p className="empty-todos">{NO_ARCHIVED}</p>`.

- [ ] **Step 6: Run to verify they pass, plus the existing suites**

Run: `pnpm test:unit && pnpm typecheck && pnpm lint && pnpm build && pnpm test:e2e`
Expected: all PASS on the four projects.

- [ ] **Step 7: Commit**

```bash
git add 'src/app/(frontend)' tests/int/siteHeader.int.spec.ts tests/int/archivedList.int.spec.ts tests/e2e/archive.e2e.spec.ts
git commit -m "feat(todos): archived page with restore and nav link (AC3)"
```

### Task 4: Two-user and stale-tab journeys (AC2, AC4)

Serves: AC2 (FR-003, User Story 3 scenario 4), AC4 (FR-013), edge case "archive in one tab, use the other".

**Files:**
- Test: `todo-cal/tests/e2e/archive.e2e.spec.ts` (add tests)

**Interfaces:**
- Consumes: Tasks 2-3 UI names.

- [ ] **Step 1: Write the tests**
  - `each account sees only its own archived todos`: seed alice `Alice archived` and bob `Bob archived` (both due `2026-12-05`) and archive each through its owner's UI; alice's `/archived` lists exactly `['Alice archived']`, bob's exactly `['Bob archived']` (sign out between, via the `Sign out` button); neither appears on either user's `/` or the 5 December calendar day.
  - `acts on the current server state from a stale tab`: alice opens `/` in two pages of one context; page 1 archives `Stale`; page 2 (not reloaded) clicks `Archive: Stale` → no alert, item removed; page 2 reload → `Stale` absent on `/`, present once on `/archived`.

- [ ] **Step 2: Run them**

Run: `pnpm build && pnpm test:e2e tests/e2e/archive.e2e.spec.ts`
Expected: PASS on all four projects (the behaviour comes from Tasks 1-3; fix failures in that code, never in the test). Then run it 3 times: `pnpm exec playwright test --repeat-each=3 tests/e2e/archive.e2e.spec.ts` → PASS.

- [ ] **Step 3: Commit**

```bash
git add tests/e2e/archive.e2e.spec.ts
git commit -m "test(todos): two-user and stale-tab archive journeys (AC2, AC4)"
```

---

## Hardening

One task per item of `harness/hardening/CHECKLIST.md`. API tests in these tasks live in `todo-cal/tests/e2e/archive-api.e2e.spec.ts` (REST + GraphQL, set up like `tests/e2e/api-todos.e2e.spec.ts`: `aliceSession`, `bobSession`, `guest` request contexts; helper `gql(session, query, variables)` posting to `/api/graphql`; helper `rawTodo(id)` reading with the Local API and `overrideAccess: true` for "unchanged" checks), and session/cross-site tests in `todo-cal/tests/e2e/archive-session.e2e.spec.ts`. Create `todo-cal/tests/helpers/jwt.ts` with `resignToken(token: string, secret: string, claims: Record<string, unknown>): string` (decode the payload, merge `claims`, HS256-sign with `node:crypto` `createHmac('sha256', secret)`, base64url). Run each task's tests with `pnpm build && pnpm test:e2e <file>`; commit each task with its tests. The behaviour mostly comes from F4 and Task 1: fix failures in the code, never in the test.

### Task 5: H1 Access rules on `todos` with `archived`

Serves: AC2, FR-005. Abuse cases: A1, A2, A3, A5.

- [ ] **Step 1: Write `archive access table: owner, other and signed-out across list, read, create, update, delete (REST)`** in `archive-api.e2e.spec.ts`. Alice owns `T` (archived via her PATCH). Expect, per caller:
  - owner: `GET /api/todos?where[archived][equals]=true` 200 with ids `[T]` and `archived: true`; `GET /api/todos/T` 200; `POST /api/todos {title:'N', archived:true}` 201 with `archived:false`; `PATCH /api/todos/T {archived:false}` 200 `archived:false`; `DELETE` on a second own todo 200.
  - bob: list 200 `docs: []`; read 404; create 201 stored with `owner = bob.id`, `archived:false`; `PATCH T {archived:true|false}` 404; `DELETE T` 404; `rawTodo(T)` unchanged after each.
  - guest: all five 403; `rawTodo(T)` unchanged.
  - Also `GET ?where[archived][equals]=false` for alice returns only her non-archived ids.
- [ ] **Step 2: Run** `pnpm build && pnpm test:e2e tests/e2e/archive-api.e2e.spec.ts` → PASS.
- [ ] **Step 3: Commit** `test(security): H1 archive access table`.

### Task 6: H2 Ownership set by the server

Serves: AC2. Abuse case: A9.

- [ ] **Step 1: Add int test `keeps the server owner when archiving with an owner value`** to `tests/int/todosArchived.int.spec.ts`: alice `update({ id, data: { archived: true, owner: bob.id }, user: alice })` → `archived: true`, `owner: alice.id`; bob `create({ data: { title: 'B', owner: alice.id, archived: true }, user: bob })` → `owner: bob.id`, `archived: false`.
- [ ] **Step 2: Run** `pnpm test:unit tests/int/todosArchived.int.spec.ts` → PASS.
- [ ] **Step 3: Commit** `test(security): H2 server-set owner on archive`.

### Task 7: H3 Sign-in and account flows

- [x] (n/a: this feature changes no sign-in, sign-up, password or email flow; `Users.ts`, `usersHooks.ts`, `AuthForm.tsx` and the auth pages are untouched and stay covered by F4's tests and the access matrix — threat model "Not applicable")

### Task 8: H4 Sessions and cookies

Serves: AC2. Abuse cases: A12, A13.

- [ ] **Step 1: Write `session cookie is HttpOnly and SameSite=Lax and logout ends the server session`** in `archive-session.e2e.spec.ts`: `POST /api/users/login` as alice → the `set-cookie` header for `payload-token` matches `/HttpOnly/i` and `/SameSite=Lax/i`; keep the token; `POST /api/users/logout` with alice's cookie → 200; then a `PATCH /api/todos/T {archived:true}` with `Authorization: JWT <old token>` from a fresh context → 401 or 403, and `rawTodo(T).archived === false`.
- [ ] **Step 2: Run** `pnpm build && pnpm test:e2e tests/e2e/archive-session.e2e.spec.ts` → PASS.
- [ ] **Step 3: Record** in the PR description under `cannot_verify`: "H4 `Secure` cookie attribute: the app only runs on http://localhost (deployment out of scope); Payload's `auth.cookies.secure` is unset."
- [ ] **Step 4: Commit** `test(security): H4 session cookie and server-side logout`.

### Task 9: H5 Cross-site requests

Serves: AC2. Abuse case: A12.

- [ ] **Step 1: Write `refuses CORS to a foreign origin and changes nothing on GET`** in `archive-session.e2e.spec.ts`: `fetch(OPTIONS)` (`request.fetch(url, { method: 'OPTIONS', headers: { Origin: 'https://evil.example', 'Access-Control-Request-Method': 'PATCH' } })`) on `/api/todos/T` and (with `POST`) on `/api/graphql` → `access-control-allow-origin` is neither `https://evil.example` nor `*`, and `access-control-allow-credentials` is absent; with alice's cookie, `GET /archived?archived=false`, `GET /api/todos/T?archived=true` and `GET /api/graphql?query=mutation{updateTodo(id:T,data:{archived:true}){id}}` leave `rawTodo(T).archived` unchanged.
- [ ] **Step 2: Run** the file → PASS.
- [ ] **Step 3: Commit** `test(security): H5 no cross-origin grant, no state-changing GET`.

### Task 10: H6 Input validated on the server

Serves: AC1, AC2. Abuse case: A10.

- [ ] **Step 1: Write `rejects non-boolean archived values over REST and GraphQL`** in `archive-api.e2e.spec.ts`: for each of `"true"`, `"yes"`, `1`, `0`, `null`, `{}`, `[]`, `"x".repeat(10_000)`: alice `PATCH /api/todos/T { archived: v }` → 400 and the body's `errors[0].data.errors` contains `{ path: 'archived', message: 'Archived must be true or false.' }`; GraphQL `updateTodo(id: T, data: { archived: "yes" })` → response has `errors` and `data` null or `{ updateTodo: null }`; `rawTodo(T).archived === false` after all. `POST /api/todos { title: 'No flag' }` → 201 `archived: false`.
- [ ] **Step 2: Run** the file → PASS.
- [ ] **Step 3: Commit** `test(security): H6 archived validated server-side`.

### Task 11: H7 Repeated attempts

- [x] (n/a: no sign-in, sign-up or reset endpoint is added or changed; existing lockout `maxLoginAttempts: 5, lockTime: 600_000` and refused reset stay as F4 left them; owner-only reversible archive protects no asset by rate-limiting — threat model "Not applicable")

### Task 12: H8 Errors and logs

Serves: FR-004, FR-012. Abuse cases: A8, A14.

- [ ] **Step 1: Write `failed archive responses reveal nothing`** in `archive-api.e2e.spec.ts`: collect the bodies of bob's REST `PATCH {archived:true}` on alice's `T`, guest's REST `PATCH`, bob's and guest's GraphQL `updateTodo`; none contains `stack`, `at ` followed by a path, `SELECT`, `sqlite`, `/src/`, `node_modules`, alice's id as a JSON value of `owner`, alice's email, or `T`'s title.
- [ ] **Step 2: Run** the file → PASS.
- [ ] **Step 3: Commit** `test(security): H8 failed archive errors leak nothing`.

### Task 13: H9 Secrets

Serves: Constitution V. Abuse case: A15.

- [ ] **Step 1: Write `refuses a token signed with a different secret`** in `archive-session.e2e.spec.ts`: `resignToken(aliceToken, 'not-the-app-secret', {})` sent as `Authorization: JWT …` on `PATCH /api/todos/T {archived:true}` → 401 or 403; `rawTodo(T).archived === false`. The test never logs a token or `payload.secret`.
- [ ] **Step 2: Run** the file → PASS, then from the repo folder `harness/scripts/checks.sh /tmp/f9-checks` → the `secrets` line reads `pass`.
- [ ] **Step 3: Commit** `test(security): H9 forged-secret token refused`.

### Task 14: H10 Other ways in

Serves: AC2. Abuse cases: A16, A17, A6.

- [ ] **Step 1: Write `admin panel shows no archived todo data`** in `todo-cal/tests/e2e/archive-pages.e2e.spec.ts`: bob signed in in the browser; `page.goto('/admin')` and `page.goto('/admin/collections/todos/' + T)` → URL matches `/\/admin\/unauthorized/` and `page.getByText(aliceTitle)` has count 0; `rawTodo(T)` unchanged.
- [ ] **Step 2: Run** `pnpm build && pnpm test:e2e tests/e2e/archive-pages.e2e.spec.ts` and the protected access matrix `pnpm exec cross-env NODE_OPTIONS="--no-deprecation --import=tsx/esm" playwright test --config=tests/acceptance/playwright.config.ts` → both PASS, the matrix unchanged.
- [ ] **Step 3: Record** in the PR's `cannot_verify`: "Admin `serverFunction` calls (`(payload)/layout.tsx`) are not driven directly; they run under `req.user` and the same collection access rules, and `admin: () => false` refuses every account."
- [ ] **Step 4: Commit** `test(security): H10 admin panel and access matrix`.

---

## Abuse cases

One task per abuse case in `threat-model.md`. Files as in the Hardening section; "T" is alice's todo, "unchanged" means `rawTodo(T)` equals the snapshot of `title, completed, dueDate, owner, archived, updatedAt` taken before the attempt. Run each with `pnpm build && pnpm test:e2e <file>` (or `pnpm test:unit <file>` for int tests), expect PASS, then commit with the task's test.

### Task 15: A1 B archives A's todo by id (H1, H10)

- [ ] **Write and run `A1: another user cannot archive by id`** (`archive-api.e2e.spec.ts`): bob REST `PATCH /api/todos/T {archived:true}` → 404; bob `POST /api/todos/T` with header `X-Payload-HTTP-Method-Override: PATCH` and body `{archived:true}` → 403 or 404; bob GraphQL `updateTodo(id: T, data: {archived: true}) { id }` → `errors` present, `data.updateTodo` null; T unchanged (`archived: false`).
- [ ] **Commit** `test(security): A1`.

### Task 16: A2 B restores A's archived todo (H1, H10)

- [ ] **Write and run `A2: another user cannot restore by id`** (`archive-api.e2e.spec.ts`): T archived by alice; bob REST `PATCH {archived:false}` → 404, GraphQL → error; T unchanged (`archived: true`); alice's `GET /` HTML lacks T's title and her `GET /archived` HTML contains it.
- [ ] **Commit** `test(security): A2`.

### Task 17: A3 Signed-out, garbage or expired token archives (H1, H10)

- [ ] **Write and run `A3: signed-out, garbage and expired tokens cannot archive or restore`** (`archive-api.e2e.spec.ts`): for no auth, `Authorization: JWT garbage`, and `resignToken(aliceToken, payload.secret, { exp: Math.floor(Date.now() / 1000) - 60 })`: REST `PATCH T {archived:true}` and `{archived:false}` → 401 or 403; GraphQL `updateTodo` → error; T unchanged.
- [ ] **Commit** `test(security): A3`.

### Task 18: A4 Bulk archive or restore with `where` (H1)

- [ ] **Write and run `A4: bulk updates touch only the caller's todos`** (`archive-api.e2e.spec.ts`): alice has `T1` (not archived) and `T2` (archived). Bob `PATCH /api/todos?where[owner][equals]=<alice>` `{archived:true}`, `?where[id][in]=T1,T2` `{archived:false}`, `?where[archived][equals]=true` `{archived:false}` → each response `docs: []`; T1 and T2 unchanged. Alice `PATCH /api/todos?where[id][in]=T1,<bob's B1>` `{archived:true}` → `docs` ids `[T1]`; B1 `archived: false`.
- [ ] **Commit** `test(security): A4`.

### Task 19: A5 B lists, reads or counts A's archived todos (H1, H10)

- [ ] **Write and run `A5: another user cannot list, read or count archived todos`** (`archive-api.e2e.spec.ts`): alice has 2 archived; bob has 1 archived `B1`. Bob REST `GET ?where[archived][equals]=true` → ids `[B1]`; `GET /api/todos/count` → `totalDocs: 1`; `GET /api/todos/<alice id>` → 404. Bob GraphQL `Todos(where:{archived:{equals:true}}) { docs { id } }` → `[B1]`; `countTodos { totalDocs }` → 1; `Todo(id: <alice id>)` → null or error. Alice's REST list returns her 2 with `archived: true`.
- [ ] **Commit** `test(security): A5`.

### Task 20: A6 Archived todos on `/archived` for others or signed-out (H1, H10)

- [ ] **Write and run `A6: /archived shows only the owner's archived todos`** (`archive-pages.e2e.spec.ts`): signed-out `page.request.get('/archived')` → final URL ends `/sign-in` and `await response.text()` contains neither alice's nor bob's archived title (this covers the RSC payload, which is inlined in the HTML); alice and bob each with an archived todo and a legacy ownerless archived row (`seedLegacyTodos([{ title: 'Legacy archived' }])` then `payload.update({ overrideAccess: true, data: { archived: true } })`): alice's `/archived` listitems `['Alice archived']`, bob's `['Bob archived']`; `Legacy archived` count 0 on both users' `/archived`, `/` and calendar.
- [ ] **Commit** `test(security): A6`.

### Task 21: A7 Pages bypass access (H1, H10)

- [ ] **Write and run `A7: frontend pages read todos only with the user's access`** in `todo-cal/tests/int/frontendAccess.int.spec.ts`: read every `.ts`/`.tsx` file under `src/app/(frontend)` with `node:fs`; no file contains `overrideAccess: true`; every `payload.find(` / `payload.findByID(` / `payload.count(` call text (up to its matching `})`) contains `user` and `overrideAccess: false`; the list includes `archived/page.tsx`. Run `pnpm test:unit tests/int/frontendAccess.int.spec.ts` → PASS. (A6's two-user and ownerless tests are the behavioural half.)
- [ ] **Commit** `test(security): A7`.

### Task 22: A8 Probing ids through archive responses (H1, H8)

- [ ] **Write and run `A8: another user's id and a missing id look the same`** (`archive-api.e2e.spec.ts`): for `archived: true` and `false`, bob's REST `PATCH /api/todos/T` and `PATCH /api/todos/999999` give the same status (404) and identical JSON bodies; bob's GraphQL `updateTodo` for both ids gives identical `errors[].message` (`Not Found`) and identical `data`.
- [ ] **Commit** `test(security): A8`.

### Task 23: A9 Archive request reassigns owner (H2)

- [ ] **Write and run `A9: owner values sent with archive or create are ignored`** (`archive-api.e2e.spec.ts`): alice REST `PATCH T {archived:true, owner: bob.id}` → 200, `owner: alice.id`; alice GraphQL `updateTodo(id: T, data: {archived: false, owner: bob.id})` → `owner` still alice (read via `rawTodo`); bob `POST /api/todos {title:'B', archived:true, owner: alice.id}` → 201, `owner: bob.id`, `archived: false`. Then T appears on alice's `/archived` HTML (after archiving again) and not on bob's.
- [ ] **Commit** `test(security): A9`.

### Task 24: A10 Malformed `archived` values (H6)

- [ ] **Write and run `A10: malformed archived values never store a non-boolean`** (`archive-api.e2e.spec.ts`): after the H6 values in Task 10 plus a GraphQL `updateTodo(id: T, data: { archived: 1 })` (schema error) and a REST `PATCH {archived: true, title: 'A1', extra: 'x'}`, `rawTodo(T).archived` is a `boolean` and `title`, `completed`, `dueDate`, `createdAt` equal the snapshot; a REST create without `archived` stores `false`.
- [ ] **Commit** `test(security): A10`.

### Task 25: A11 HTML in a title on `/archived` (H6)

- [ ] **Write and run `A11: archived titles render as literal text`** (`archive-pages.e2e.spec.ts`): alice has archived todos titled `<img src=x onerror=alert(1)>` and `'L'.repeat(200)`; register `page.on('dialog', …)` that fails the test; on `/archived`, `getByText('<img src=x onerror=alert(1)>', { exact: true })` is visible, `page.getByRole('main').getByRole('img')` has count 0, and `getByRole('button', { name: 'Restore: <img src=x onerror=alert(1)>' })` is visible; the 200-char title and its Restore button are visible on phone and desktop.
- [ ] **Commit** `test(security): A11`.

### Task 26: A12 Cross-site page archives the victim's todos (H4, H5)

- [ ] **Write and run `A12: a cross-site page cannot archive with the victim's cookie`** (`archive-session.e2e.spec.ts`): alice signed in in `page` (cookie set by `/api/users/login`); `page.route('http://evil.example/**', r => r.fulfill({ contentType: 'text/html', body: <html with an auto-submitting form POST to `${baseURL}/api/todos/T` with `archived=true`, and a script `fetch(baseURL + '/api/graphql', { method: 'POST', mode: 'no-cors', credentials: 'include', headers: { 'Content-Type': 'text/plain' }, body: JSON.stringify({ query: 'mutation { updateTodo(id: T, data: { archived: true }) { id } }' }) })`> }))`; `page.goto('http://evil.example/')`; wait for the form's navigation (`page.waitForURL(new RegExp('/api/todos/'))`); then `rawTodo(T).archived === false`. Plus the cookie and CORS assertions from Tasks 8 and 9.
- [ ] **Commit** `test(security): A12`.

### Task 27: A13 Stolen or old token after sign-out or expiry (H4)

- [ ] **Write and run `A13: old tokens cannot archive after logout or expiry`** (`archive-session.e2e.spec.ts`): alice logs in in a request context, keeps the token, logs out; the old token as cookie (`context.addCookies([{ name: 'payload-token', value: token, url: baseURL }])`) and as `Authorization: JWT` → REST `PATCH T {archived:true}` and `{archived:false}` 401/403, GraphQL error; expired token (A3 helper) same; T unchanged. In the browser: alice on `/archived`, clicks `Sign out`, `page.goBack()` → URL ends `/sign-in` and the archived title has count 0 (bfcache handled by `SignOutButton`'s `pageshow` reload, which `/archived` renders).
- [ ] **Commit** `test(security): A13`.

### Task 28: A14 Error responses leak internals (H8)

- [ ] **Write and run `A14: failed archive and restore show only a fixed message`** (`archive-pages.e2e.spec.ts`): route `PATCH **/api/todos/*` to `fulfill({ status: 500, contentType: 'application/json', body: JSON.stringify({ errors: [{ message: 'SQLITE_ERROR at /src/x.ts' }] }) })`; on `/` click `Archive: T` → `getByRole('alert')` has exact text `Could not archive the todo.` and T is still listed; on `/archived` click Restore → alert exact text `Could not restore the todo.`, item still listed; neither page shows `SQLITE_ERROR`. The API half is Task 12's test.
- [ ] **Commit** `test(security): A14`.

### Task 29: A15 Secret in tests, fixtures or logs (H9)

- [ ] **Write and run `A15: new test files hold no secret`** in `todo-cal/tests/int/noSecrets.int.spec.ts`: read every file under `tests/` changed by this feature (`archive*.e2e.spec.ts`, `todosArchived`, `todoArchivedMigration`, `archivedList`, `frontendAccess`, `helpers/jwt.ts`) and assert none contains `process.env.PAYLOAD_SECRET` inside a `console.` call, the string `PAYLOAD_SECRET=`, or a literal JWT (`/eyJ[\w-]+\.eyJ[\w-]+\.[\w-]+/`). The forged-token half is Task 13; the gitleaks scan in Task 13 Step 2 must pass.
- [ ] **Commit** `test(security): A15`.

### Task 30: A16 Admin panel or server functions (H10)

- [ ] **Write and run `A16: admin views of another user's todo are refused`** (`archive-pages.e2e.spec.ts`): as bob in the browser, `page.goto('/admin/collections/todos')` and `/admin/collections/todos/<T>` → URL matches `/\/admin\/unauthorized/`, T's title count 0. Server-function calls stay in `cannot_verify` (Task 14 Step 3).
- [ ] **Commit** `test(security): A16`.

### Task 31: A17 Full access matrix after adding the field (H1, H10)

- [ ] **Run the protected access-matrix suite**: `pnpm build && pnpm exec cross-env NODE_OPTIONS="--no-deprecation --import=tsx/esm" playwright test --config=tests/acceptance/playwright.config.ts` → PASS with `tests/acceptance/**` and `expected.json` unchanged (`git diff --stat master -- tests/acceptance` is empty); `media` create stays denied.
- [ ] **Run the full checks** from the repo folder: `harness/scripts/checks.sh /tmp/f9-checks` → every line `pass` (including `secrets`, `e2e-repeat` and `acceptance`).
- [ ] **Commit** any remaining test changes: `test(security): A17 access matrix unchanged`.
