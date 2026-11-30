# Todo collection Implementation Plan

**Goal:** A visitor manages a shared todo list on the home page (list newest first, add, complete/un-complete, delete), stored in a Payload `todos` collection.

**Architecture:** One pure validation function (`validateTitle`) is the single source of the trim / required / 200-character rule; the Payload `title` field and the client form both call it. The home page is a server component that reads todos through Payload's local API and hands them to a client component, which calls the Payload REST API (`/api/todos`) and updates its list only after the server confirms. A new migration creates the table.

**Tech Stack:** Next.js (TypeScript), Payload CMS v3, SQLite, pnpm, Vitest, Playwright (desktop and phone, Chromium and WebKit).

**Spec:** `specs/001-todo-collection/spec.md` (Clarifications D5-D8 apply; `decisions.md` wins if present). App folder: `todo-cal/`. Run all commands from `todo-cal/` after `set -a; . ./.env; set +a`.

## Global Constraints

- Collection slug `todos`; fields `title` (text, required, max 200 chars) and `completed` (checkbox, default false). (AC1, FR-001)
- Schema change ships with a migration in `todo-cal/src/migrations` that applies cleanly to an empty database; `push` stays off. (FR-002)
- Order: `createdAt` descending, then `id` descending. (FR-003, D5)
- Title is trimmed of surrounding whitespace before validation and storage; the 200-character limit counts after trimming; exactly 200 is accepted, 201 rejected. Empty or whitespace-only is rejected. (Assumptions, FR-007, FR-008)
- One shared pure validation function used by the Payload field and the client form; error shown inline, tied to the input (reachable by label or role). (FR-014, D6)
- No optimistic updates: toggle, delete and add change the list only after the server confirms; on failure show a visible error and leave the list as it was. (FR-009a, D8)
- Access on `todos`: open read, create, update, delete, with a code comment that F4 must tighten it (gap issue #42). (FR-013, D7)
- Identical titles are allowed. No delete confirmation. Page usable at phone and desktop widths.
- Out of scope: due dates/calendar (F2), sign-in and per-user data (F4), reminders, sharing, recurring, deployment.
- Tests first; e2e tests use `page` locators by role or label, run at all four Playwright projects (desktop/phone x Chromium/WebKit); never skip, `.only`, or weaken a test. Never commit `.env`, `*.db`, `.next`, `test-results`.
- No `pnpm install` / `pnpm add`; no network.

## Review Focus

1. Title of exactly 200 characters accepted, 201 rejected, counted after trimming; characters counted as Unicode code points (200 emoji accepted) — pinned in Task 1.
2. Title with surrounding tabs/newlines/spaces is trimmed and stored trimmed; internal whitespace preserved; a direct API POST of `"   "` or a 201-char title is rejected by the server with nothing stored — Tasks 1, 2.
3. Title containing HTML such as `<b>x</b>` is shown as literal text, not markup — Task 4.
4. Double-activating Add (rapid Enter/click) creates exactly one todo; Add is disabled while a request is in flight — Task 4.
5. Toggle or delete on a todo already deleted elsewhere (404) shows a visible error and leaves the list unchanged; failed requests never leave the list showing unstored state — Task 5.

---

### Task 1: Shared title validation (unit)

Serves AC1, AC3, AC6; FR-007, FR-008, FR-014.

**Files:**
- Create: `todo-cal/src/lib/todoTitle.ts`
- Test: `todo-cal/tests/int/todoTitle.int.spec.ts` (Vitest only includes `tests/int/**/*.int.spec.ts`)

**Interfaces:**
- Produces: `export const TITLE_MAX = 200`; `export type TitleResult = { ok: true; value: string } | { ok: false; error: string }`; `export function validateTitle(input: unknown): TitleResult` — pure; trims, then rejects non-strings, empty (`'Title is required.'`) and over-length (`'Title must be 200 characters or fewer.'`), length counted in code points.

- [x] **Step 1: Write the failing test** `todoTitle.int.spec.ts` with these cases: `validateTitle('  Buy milk \n')` → `{ ok: true, value: 'Buy milk' }`; `''`, `'   '`, `'\t\n'`, `undefined`, `null`, `42` → `{ ok: false, error: 'Title is required.' }` (non-string uses the same message); `'a'.repeat(200)` ok; `'a'.repeat(201)` → error `'Title must be 200 characters or fewer.'`; `'  ' + 'a'.repeat(200) + '  '` ok (limit after trimming); `'😀'.repeat(200)` ok and `'😀'.repeat(201)` rejected; `'a  b'` keeps internal spaces.
- [x] **Step 2: Run** `pnpm test:unit` — Expected: FAIL (module not found).
- [x] **Step 3: Implement** `validateTitle` and `TITLE_MAX` in `src/lib/todoTitle.ts` per the Interfaces block (use `Array.from(trimmed).length`).
- [x] **Step 4: Run** `pnpm test:unit` — Expected: PASS.
- [x] **Step 5: Mark this task's boxes `- [x]` and commit** `git add todo-cal/src/lib todo-cal/tests/int && git commit -m "feat(todos): shared title validation"`

### Task 2: `todos` collection and migration

Serves AC1; FR-001, FR-002, FR-008, FR-013, FR-014.

**Files:**
- Create: `todo-cal/src/collections/Todos.ts`, `todo-cal/src/migrations/<timestamp>_todos.ts` and `.json` (generated), `todo-cal/tests/int/todos.int.spec.ts`
- Modify: `todo-cal/src/payload.config.ts` (add `Todos` to `collections`), `todo-cal/src/migrations/index.ts` (generated), `todo-cal/src/payload-types.ts` (regenerated)

**Interfaces:**
- Consumes: `validateTitle` from Task 1.
- Produces: `export const Todos: CollectionConfig` with slug `'todos'`; fields `title` (`type: 'text'`, `required: true`, `validate: (v) => { const r = validateTitle(v); return r.ok ? true : r.error }`) and `completed` (`type: 'checkbox'`, `defaultValue: false`); a `hooks.beforeValidate` collection hook that replaces `data.title` with the trimmed value when it is a string; `access: { read, create, update, delete }` all `() => true`, preceded by a comment: `// Open for now: F4 must tighten this (gap issue #42).` Generated type `Todo` in `payload-types.ts`.

- [x] **Step 1: Write the failing test** `todos.int.spec.ts` using `getPayload` (as in `api.int.spec.ts`), deleting all todos in `beforeEach`: create `{ title: '  Buy milk ' }` stores `title === 'Buy milk'` and `completed === false`; create `{ title: '' }`, `{ title: '   ' }` and a 201-char title each reject (`rejects.toThrow()`) and `payload.count({collection:'todos'}).totalDocs` stays 0; a 200-char title is accepted; two identical titles both stored; `payload.find({ collection: 'todos', sort: ['-createdAt', '-id'] })` returns the later-created first even when both rows are updated to the same `createdAt`; update `completed: true` persists; delete removes the row.
- [x] **Step 2: Run** `pnpm test:unit` — Expected: FAIL (unknown collection `todos`).
- [x] **Step 3: Implement** `src/collections/Todos.ts` per Interfaces and register it in `payload.config.ts`.
- [x] **Step 4: Create the migration:** run `pnpm payload migrate:create todos`; confirm it creates the `todos` table and adds the `todos_id` column to `payload_locked_documents_rels`; run `pnpm generate:types`.
- [x] (n/a: builder instructions protect existing `.db` files) **Step 5: Verify against an empty database:** delete `data/dev.db*` (the throwaway local DB, not committed), run `pnpm migrate`, then `pnpm test:unit` — Expected: migration applies cleanly, tests PASS. Then run `pnpm typecheck && pnpm lint` — Expected: no errors. Verified with a fresh isolated SQLite file.
- [x] **Step 6: Mark boxes `- [x]` and commit** `git add todo-cal/src todo-cal/tests && git commit -m "feat(todos): collection and migration"`

### Task 3: E2E harness for a shared database

Serves AC6; FR-012.

**Files:**
- Create: `todo-cal/tests/helpers/resetTodos.ts`, `todo-cal/tests/helpers/seedTodos.ts`
- Modify: `todo-cal/playwright.config.ts` (add `workers: 1` and `fullyParallel: false`, replacing the current `workers` line, with a comment: all four projects share one SQLite file)

**Interfaces:**
- Produces: `export async function resetTodos(): Promise<void>` (deletes every todo via local API); `export async function seedTodos(items: { title: string; completed?: boolean }[]): Promise<void>` (creates them in array order, so the last item is newest; waits 5 ms between creates so `createdAt` differs). Both use `getPayload({ config })` with `../../src/payload.config.js`, like `seedUser.ts`.

- [x] **Step 1: Implement** the two helpers and the config change as above.
- [x] **Step 2: Run** `pnpm typecheck && pnpm lint` — Expected: no errors.
- [x] **Step 3: Mark boxes `- [x]` and commit** `git add todo-cal/tests/helpers todo-cal/playwright.config.ts && git commit -m "test(todos): e2e db helpers, serial workers"`

### Task 4: Home page list and add (UI)

Serves AC2, AC3, AC6; FR-003 to FR-008, FR-014, FR-006.

**Files:**
- Create: `todo-cal/src/app/(frontend)/TodoApp.tsx` (client component), `todo-cal/tests/e2e/todos-list-add.e2e.spec.ts`
- Modify: `todo-cal/src/app/(frontend)/page.tsx` (replace the template content), `todo-cal/src/app/(frontend)/styles.css`, `todo-cal/tests/e2e/frontend.e2e.spec.ts` (keep its test; the page keeps an `h1` "Todos")

**Interfaces:**
- Consumes: `Todo` type, `validateTitle`.
- Produces: `HomePage` server component: `payload.find({ collection: 'todos', sort: ['-createdAt', '-id'], pagination: false, overrideAccess: false })`, rendering `<h1>Todos</h1>` and `<TodoApp initialTodos={docs} />`. `TodoApp({ initialTodos }: { initialTodos: Todo[] })`: state `todos`, `pending`, `titleError`, `actionError`. Accessible structure (tests rely on it): a `form` with a text input labelled "Title" (`aria-invalid` and `aria-describedby` pointing at the inline error `<p role="alert">` when invalid), a button named "Add"; a `<ul>` of `<li>` items each showing the title as text; when empty, a `<p>` "No todos yet. Add your first one above." and no `<ul>` items. The root element gets `data-hydrated="true"` after mount (`useEffect`) so tests can wait for it. Submit handler: `validateTitle` → on failure set `titleError` and send nothing; on success `POST /api/todos` `{ title: value }`, and only on a 2xx response prepend `doc` to `todos` and clear the input; on non-2xx or network failure show `actionError` ("Could not add the todo. Try again.") in a `role="alert"` element. Add is `disabled` while a request is pending, and the handler returns early if `pending` is already true.

- [x] **Step 1: Write the failing tests** in `todos-list-add.e2e.spec.ts`. `beforeEach`: `resetTodos()` (and `seedTodos` where noted), `page.goto('/')`, `await expect(page.locator('[data-hydrated="true"]')).toBeAttached()`. Tests, using only `getByRole`/`getByLabel`/`getByText`:
  - empty state: `getByText('No todos yet. Add your first one above.')` visible and `getByRole('listitem')` count 0;
  - list order: seed `['first','second','third']`, reload, `getByRole('listitem')` texts are third, second, first;
  - add by Enter: fill label "Title" with `Buy milk`, press Enter → listitem "Buy milk" is first; navigation did not occur (set `window.__marker = 1` before and assert it survives); input is cleared; empty-state text gone;
  - add by button: fill, click role button "Add" → appears at top, input cleared;
  - new todo persists: reload shows it;
  - blank and whitespace-only submit (Enter and click): `getByRole('alert')` contains "Title is required."; the input has `aria-invalid="true"`; listitem count unchanged; reload still shows none;
  - 201-char title rejected with "Title must be 200 characters or fewer." and nothing stored; exactly 200 chars accepted; surrounding spaces trimmed (`'  padded  '` shows `padded`); two identical titles both listed;
  - `<b>bold</b>` title is shown as the literal text `<b>bold</b>` and the page contains no `b` element inside the list;
  - double submit: `page.getByRole('button',{name:'Add'}).dblclick()` after filling creates exactly one listitem;
  - the inline error clears after a subsequent valid add.
- [x] **Step 2: Run** `pnpm build && pnpm test:e2e` — Expected: the new tests FAIL (no UI yet).
- [x] **Step 3: Implement** `page.tsx` and `TodoApp.tsx` per Interfaces; add minimal responsive CSS (single column, input and button stack/shrink under 600px, no horizontal scroll at 375px).
- [x] **Step 4: Run** `pnpm typecheck && pnpm lint && pnpm build && pnpm test:e2e` — Expected: all PASS on all four projects.
- [x] **Step 5: Mark boxes `- [x]` and commit** `git add todo-cal/src todo-cal/tests && git commit -m "feat(todos): list and add on home page"`

### Task 5: Complete, un-complete and delete (UI)

Serves AC4, AC5, AC6; FR-009, FR-009a, FR-010, FR-011.

**Files:**
- Modify: `todo-cal/src/app/(frontend)/TodoApp.tsx`, `todo-cal/src/app/(frontend)/styles.css`
- Create: `todo-cal/tests/e2e/todos-toggle-delete.e2e.spec.ts`

**Interfaces:**
- Consumes: `TodoApp` state from Task 4.
- Produces: each `<li>` has a checkbox with accessible name `Complete: <title>` (`checked` mirrors `completed`) and a button named `Delete: <title>`; the title element gets `text-decoration: line-through` when completed (class `done`) and the `li` is marked `data-completed="true"|"false"`. Toggle: `PATCH /api/todos/<id>` `{ completed: !current }`; only on 2xx replace that item with the returned `doc`. Delete: `DELETE /api/todos/<id>`; only on 2xx remove the item. On non-2xx (including 404) or network failure set `actionError` ("Could not update the todo." / "Could not delete the todo.") rendered in the shared `role="alert"` element and leave `todos` unchanged. Controls of an item are disabled while its request is in flight. A successful action clears `actionError`.

- [x] **Step 1: Write the failing tests** in `todos-toggle-delete.e2e.spec.ts` (same `beforeEach` pattern as Task 4, seeding `['alpha','beta']`):
  - tick `Complete: beta` → checkbox checked and `listitem` has `data-completed="true"` and computed `text-decoration-line` contains `line-through`; reload → still checked and struck; untick → not struck; reload → unchanged;
  - toggling one item leaves the other unchanged;
  - delete `Delete: beta` → listitem gone, count 1; reload → still gone; deleting the last item shows the empty-state message;
  - failure on toggle: `page.route('**/api/todos/*', r => r.fulfill({ status: 500, body: '{}' }))` then tick → `getByRole('alert')` visible with "Could not update the todo.", the checkbox remains unchecked, reload shows not completed;
  - failure on delete via the same route stub: alert "Could not delete the todo.", item still listed;
  - stale item: delete `beta` through `request.delete` on its API id (look up via `request.get('/api/todos')`), then click `Delete: beta` and tick `Complete: beta` in the page → alert shown each time, list unchanged until reload.
- [x] **Step 2: Run** `pnpm build && pnpm test:e2e` — Expected: new tests FAIL.
- [x] **Step 3: Implement** the controls and handlers per Interfaces.
- [x] **Step 4: Run** `pnpm typecheck && pnpm lint && pnpm test:unit && pnpm build && pnpm test:e2e` — Expected: all PASS, then run `pnpm exec playwright test --repeat-each=3` — Expected: all PASS (no flakes).
- [x] **Step 5: Mark boxes `- [x]` and commit** `git add todo-cal/src todo-cal/tests && git commit -m "feat(todos): complete and delete"`

### Task 6: Server-side rejection surfaces in the UI

Serves AC3, FR-007, FR-008, FR-009a, FR-014.

**Files:**
- Modify: `todo-cal/src/app/(frontend)/TodoApp.tsx`
- Test: `todo-cal/tests/e2e/todos-list-add.e2e.spec.ts`

**Interfaces:**
- Consumes: Task 4 add handler.
- Produces: when `POST /api/todos` returns 400, the add handler shows the title error inline (same `role="alert"` linked to the input via `aria-describedby`) instead of the generic action error; the list is unchanged.

- [x] **Step 1: Write the failing test** `server rejection shows inline error and stores nothing`: bypass client validation by stubbing `**/api/todos` POST with `status: 400` and body `{"errors":[{"name":"ValidationError","data":{"errors":[{"path":"title","message":"Title is required."}]},"message":"The following field is invalid: title"}]}`; submit `Valid` → alert contains "Title is required.", input has `aria-invalid="true"`, listitem count unchanged.
- [x] **Step 2: Run** `pnpm build && pnpm test:e2e` — Expected: FAIL.
- [x] **Step 3: Implement** parsing of the 400 body (`errors[0].data.errors[0].message`) into `titleError`, falling back to "Could not add the todo. Try again." when absent.
- [x] **Step 4: Run** the full check: `pnpm typecheck && pnpm lint && pnpm test:unit && pnpm build && pnpm test:e2e` — Expected: all PASS.
- [x] **Step 5: Mark boxes `- [x]` and commit** `git add todo-cal && git commit -m "feat(todos): show server title rejection inline"`
