---

description: "Task list for 001-todo-list (GitHub issue #5)"
---

# Tasks: Todo list (list, add, complete, delete)

**Input**: Design documents from `specs/001-todo-list/` (spec.md, plan.md, research.md, data-model.md, contracts/, quickstart.md)

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/home-page-ui.md, contracts/todos-rest-api.md

**Tests**: REQUIRED. AC6 and Constitution II ask for them. Every AC has at least one automated test, and its title starts with `ACn:`. Playwright specs in `todo-cal/tests/e2e/` run under **both** the `desktop` and `phone` projects (plus `phone-webkit` in CI) because `playwright.config.ts` runs every spec on every project. An e2e task is done only when its tests pass on `desktop` **and** `phone` (`pnpm test:e2e` runs both).

**Organization**: Tasks are grouped by user story. Every task cites the AC(s) it serves. All paths are relative to the repo root. Run commands from `todo-cal/`.

## Format: `[ID] [P?] [Story] Description (ACn)`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: The user story the task belongs to (US1–US4)

## Exact strings (from contracts/home-page-ui.md; tests rely on them)

`Title is required` · `Title must be 200 characters max` · `Could not save. Please try again.` · `No todos yet.` · form `Add todo` · input label `New todo` · button `Add` · list `Todos` · checkbox `Mark "<title>" complete` · button `Delete "<title>"`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Make sure the existing skeleton builds and passes before any change.

- [X] T001 Run `pnpm install`, then `pnpm typecheck`, `pnpm lint` and `pnpm test:unit` in `todo-cal/` to confirm a green baseline. Create `todo-cal/.env` from `todo-cal/.env.example` with a random `PAYLOAD_SECRET` if it is missing, and never commit it (AC1–AC6 baseline, Constitution II/IV)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: The shared title rule, the `todos` collection, its migration and types. Every user story depends on these.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

### Tests for the title rule (write first, they must FAIL before T003)

- [X] T002 [P] Write unit tests in `todo-cal/tests/unit/todoTitle.test.ts` for the rule in data-model.md "Validation rule" (`validateTodoTitle`, `normalizeTodoTitle`, `TODO_TITLE_MAX`). Name them after the ACs, for example: `AC6: empty title is rejected with "Title is required"`, `AC6: whitespace-only title (spaces/tabs) is rejected`, `AC6: non-string title is rejected`, `AC1: title of exactly 200 characters after trimming is accepted`, `AC1: title of 201 characters is rejected with "Title must be 200 characters max"`, `AC1: surrounding whitespace is trimmed before the length check` (200 chars plus padding is accepted), `AC3: normalizeTodoTitle trims strings and returns '' for non-strings` (AC1, AC3, AC6)

### Implementation

- [X] T003 Create the pure module `todo-cal/src/lib/todoTitle.ts`, with no Payload/Next imports, exporting `TODO_TITLE_MAX = 200`, `normalizeTodoTitle(value: unknown): string` and `validateTodoTitle(value: unknown): true | string`, exactly as given in data-model.md "Validation rule" (this is the canonical rule for data-model.md `Todo.title`). Make T002 pass (AC1, AC3, AC6; FR-002)
- [X] T004 Create the Payload collection `todo-cal/src/collections/Todos.ts`: slug `todos`; field `title` per data-model.md `Todo.title` (`required`, `maxLength`, field `hooks.beforeValidate` returning `normalizeTodoTitle(value)`, `validate` delegating to `validateTodoTitle`); field `completed` per data-model.md `Todo.completed`; admin `useAsTitle`/`defaultColumns` and `defaultSort: ['-createdAt', '-id']` per data-model.md (the ordering uses data-model.md `Todo.createdAt` and `Todo.id`); explicit `access` `read/create/update/delete: () => true` with a comment saying F4 replaces these with owner-only rules (AC1; FR-001, FR-002, FR-009; Constitution V)
- [X] T005 Register `Todos` in `todo-cal/src/payload.config.ts` (`collections: [Users, Todos]`) (AC1)
- [X] T006 **Migration (schema change)**: point `DATABASE_URL` at a scratch SQLite file that has the init migration applied (`pnpm payload migrate`). Then run `pnpm payload migrate:create todos` and commit the generated `todo-cal/src/migrations/<timestamp>_todos.ts`, `<timestamp>_todos.json` and the updated `todo-cal/src/migrations/index.ts`. Check the generated SQL against data-model.md "Storage (migration)" (table `todos` with `title` NOT NULL, `completed` default false, timestamps and indexes, plus `todos_id` on `payload_locked_documents_rels`). Do not hand-write the migration, and do not commit the scratch DB (AC1; Constitution III)
- [X] T007 Run `pnpm generate:types` and commit the regenerated `todo-cal/src/payload-types.ts`, which must contain `interface Todo`. Run `pnpm generate:importmap` and commit `todo-cal/src/app/(payload)/admin/importMap.js` only if it changed. Commit T004–T007 together (the schema and its migration go in one commit) (AC1)
- [X] T008 Add the shared e2e helper `todo-cal/tests/e2e/helpers/todos.ts`. It provides `clearTodos(request)`, which calls `DELETE /api/todos?where[id][exists]=true` per contracts/todos-rest-api.md "Bulk delete", and `createTodo(request, title)`, which calls `POST /api/todos` and returns `doc`. Each test calls `clearTodos` in `beforeEach` (research.md R8) (AC2–AC5 test isolation)

**Checkpoint**: `pnpm test:unit` is green, `pnpm payload migrate` on a fresh DB creates `todos`, and `pnpm typecheck` passes.

---

## Phase 3: User Story 1 - See my todos (Priority: P1) 🎯 MVP — AC1, AC2

**Goal**: The home page lists all stored todos newest first and shows `No todos yet.` when there are none.

**Independent Test**: Clear the todos via REST and load `/` to see the empty state. Seed "A" then "B" via REST and reload. "B" is listed above "A".

### Tests for User Story 1 (write first, must FAIL before implementation)

- [X] T009 [P] [US1] In `todo-cal/tests/e2e/todos.spec.ts`, add `test.describe('US1 list')` with a `beforeEach` that calls `clearTodos`. Add these tests, which run on `desktop` and `phone`: `AC2: shows the empty-state message when there are no todos` (`No todos yet.` is visible and the `Todos` list has 0 `listitem`s), and `AC2: lists todos newest first` (create "A" then "B" via `createTodo`, `page.goto('/')`, and the first listitem contains "B", the second "A") (AC2)
- [X] T010 [P] [US1] In `todo-cal/tests/e2e/todos.spec.ts`, add the API tests `AC1: server rejects an empty or whitespace-only title` (`POST /api/todos` with `{"title":"   "}` returns 400 with message `Title is required`, and a later `GET /api/todos` shows no new doc), `AC1: server rejects a 201-character title` (400, `Title must be 200 characters max`), `AC1: server trims the title and defaults completed to false` (POST `"  Trim me  "` returns 201, `doc.title === "Trim me"` and `doc.completed === false`) per contracts/todos-rest-api.md "Create" and data-model.md `Todo.title` and `Todo.completed`. These need only `request`, so they run per project with no viewport dependence (AC1; FR-002; SC-003)

### Implementation for User Story 1

- [X] T011 [US1] Rewrite `todo-cal/src/app/(frontend)/page.tsx` as an async server component with `export const dynamic = 'force-dynamic'`. It calls `getPayload({ config })` and `payload.find({ collection: 'todos', sort: ['-createdAt', '-id'], limit: 0, pagination: false })` (ordering by data-model.md `Todo.createdAt` then `Todo.id`, descending), keeps the `Todo + Calendar` h1 unchanged, and passes `docs` to `<TodoList initialTodos={docs} />` (AC2; FR-003; research.md R3, R4)
- [X] T012 [US1] Create the client component `todo-cal/src/app/(frontend)/TodoList.tsx` (`'use client'`). It holds the `todos` state from `initialTodos`, renders `<ul aria-label="Todos">` with one `<li>` per todo (title in `<span className="todo-title">` as a plain React text child, so no `dangerouslySetInnerHTML`), and shows `No todos yet.` when the list is empty, per contracts/home-page-ui.md (AC2; FR-004)
- [X] T013 [US1] Add base list styles in `todo-cal/src/app/(frontend)/styles.css`: list layout, `.todo-title { overflow-wrap: anywhere; }`, and no fixed widths that cause horizontal scroll at 375px (AC2; FR-010)

**Checkpoint**: T009 and T010 pass on `desktop` and `phone`. The existing `tests/e2e/smoke.spec.ts` still passes.

---

## Phase 4: User Story 2 - Add a todo (Priority: P1) — AC3

**Goal**: Typing a title and pressing Enter or Add creates the todo through REST. It appears at the top without a full reload. Invalid titles show a visible message.

**Independent Test**: From an empty list, add one todo with Enter and one with Add. Both appear at the top with no navigation and are still there after reload. Empty, whitespace-only and 201-character titles show the alert, and nothing is created.

### Tests for User Story 2 (write first, must FAIL before implementation)

- [X] T014 [P] [US2] In `todo-cal/tests/e2e/todos.spec.ts`, add `test.describe('US2 add')` (with `clearTodos` in `beforeEach`) and these tests, which run on `desktop` and `phone`:
  - `AC3: adds a todo by pressing Enter without a full page reload`: set `window.__noReload = true` before typing, fill `New todo` with "Buy milk" and press Enter. "Buy milk" is the first listitem, `window.__noReload` is still `true` (no navigation), and the input is empty. After `page.reload()`, "Buy milk" is still listed.
  - `AC3: adds a todo with the Add button without a full page reload`: same as above, but with "Call Bob" and a click/tap on `Add`, placed above an existing todo.
  - `AC3: rejects an empty title with a visible message`: press Enter on an empty input. `alert` has `Title is required` and the list has 0 items. The same happens when clicking `Add` with "   \t".
  - `AC3: rejects a title over 200 characters with a visible message`: the input has no `maxlength` attribute. Fill 201 chars and submit. `alert` has `Title must be 200 characters max` and nothing is created (confirm with `GET /api/todos`).
  - `AC3: validation message clears after a valid submit`.
  - `AC3: rapid repeated Enter creates only one todo`: press Enter twice quickly. `GET /api/todos` shows `totalDocs === 1` (FR-012).
  - `AC3: shows an error and leaves the list unchanged when the server fails`: use `page.route('**/api/todos', r => r.fulfill({ status: 500 }))` for POST. `alert` has `Could not save. Please try again.` and the list is unchanged (FR-012, edge case). (AC3)

### Implementation for User Story 2

- [X] T015 [US2] In `todo-cal/src/app/(frontend)/TodoList.tsx`, add `<form aria-label="Add todo">` with a labelled input `New todo` (no `maxLength`) and a submit `<button>Add</button>`. On submit (this covers Enter): `preventDefault`, run `validateTodoTitle` from `todo-cal/src/lib/todoTitle.ts` (data-model.md `Todo.title`), and show the message in a `role="alert"` element if it fails. Otherwise set `creating=true` (input and Add disabled) and `fetch('POST /api/todos', { title: normalizeTodoTitle(value) })`. On 2xx, prepend `json.doc`, clear the alert, clear the input and refocus it. On 400, show the first `errors[0].data.errors[].message`. On any other failure or network error, show `Could not save. Please try again.` and leave the list unchanged. Finally set `creating=false`. Follow contracts/todos-rest-api.md "Create" and "Client error handling" (AC3; FR-005, FR-006, FR-012)
- [X] T016 [US2] Style the add form in `todo-cal/src/app/(frontend)/styles.css`: the input and the Add button are at least 44px tall, the Add button is at least 44×44px, the form wraps at 375px, and the alert is visible (AC3; FR-010)

**Checkpoint**: T014 passes on `desktop` and `phone`. US1 tests still pass.

---

## Phase 5: User Story 3 - Complete / un-complete a todo (Priority: P2) — AC4

**Goal**: A per-todo checkbox toggles `completed` through `PATCH`. Completed titles are struck through, and the state survives a reload.

**Independent Test**: Add a todo and tick it. It is struck through. Reload: it is still ticked and struck. Untick and reload: it is not struck.

### Tests for User Story 3 (write first, must FAIL before implementation)

- [X] T017 [P] [US3] In `todo-cal/tests/e2e/todos.spec.ts`, add `test.describe('US3 complete')` (with `clearTodos` plus `createTodo` in `beforeEach`) and these tests, which run on `desktop` and `phone`:
  - `AC4: ticking the checkbox marks the todo complete and strikes it through`: check `Mark "<title>" complete`. It `toBeChecked()` and `.todo-title` has `toHaveCSS('text-decoration-line', 'line-through')`.
  - `AC4: completed state survives a page reload`.
  - `AC4: unticking returns it to not complete and that survives a reload`: after the reload, the checkbox is unchecked and `text-decoration-line` is `none`.
  - `AC4: completing a todo does not change its position`.
  - `AC4: a failed toggle shows an error and leaves the checkbox unchanged`: `page.route` returns 500 for PATCH. `alert` has `Could not save. Please try again.` and the checkbox is still unchecked (FR-012). (AC4)

### Implementation for User Story 3

- [X] T018 [US3] In `todo-cal/src/app/(frontend)/TodoList.tsx`, render a controlled `<input type="checkbox" aria-label={`Mark "${title}" complete`} checked={!!todo.completed}>` per item (data-model.md `Todo.completed`). On change, mark that id as pending (checkbox disabled) and send `PATCH /api/todos/:id` with `{ completed: !todo.completed }`. On 2xx, replace the item in place with `json.doc` (no re-sort). On failure, show the `Could not save. Please try again.` alert and keep the old state. Set `data-completed` on the `<li>` when `completed` is true. Follow contracts/todos-rest-api.md "Update" (AC4; FR-007, FR-012)
- [X] T019 [US3] In `todo-cal/src/app/(frontend)/styles.css`, add `li[data-completed] .todo-title { text-decoration: line-through; }` and give the checkbox a hit area of at least 44×44px (for example a wrapping label or padding) (AC4; FR-010)

**Checkpoint**: T017 passes on `desktop` and `phone`. US1 and US2 tests still pass.

---

## Phase 6: User Story 4 - Delete a todo (Priority: P2) — AC5

**Goal**: A per-todo delete button removes the todo through `DELETE`. It stays gone after a reload, and the empty state returns when the last todo is deleted.

**Independent Test**: Add "A" and "B", then delete "A". "A" is gone and "B" remains. Reload: "A" is still gone. Delete "B": `No todos yet.` is shown.

### Tests for User Story 4 (write first, must FAIL before implementation)

- [X] T020 [P] [US4] In `todo-cal/tests/e2e/todos.spec.ts`, add `test.describe('US4 delete')` (with `clearTodos` plus `createTodo` "A" and "B" in `beforeEach`) and these tests, which run on `desktop` and `phone`:
  - `AC5: deleting a todo removes it from the list and others remain`: click `Delete "A"`. "A" is not visible and "B" is visible.
  - `AC5: a deleted todo stays gone after reload`.
  - `AC5: deleting the last todo shows the empty-state message`: delete both. `No todos yet.` is visible (AC2 + AC5).
  - `AC5: a failed delete shows an error and keeps the todo`: `page.route` returns 500 for DELETE. `alert` has `Could not save. Please try again.` and "A" is still listed (FR-012). (AC2, AC5)

### Implementation for User Story 4

- [X] T021 [US4] In `todo-cal/src/app/(frontend)/TodoList.tsx`, add `<button aria-label={`Delete "${title}"`}>` per item. On click, mark the id as pending (button disabled) and send `DELETE /api/todos/:id`. On 2xx, remove the item from state, which shows the empty state when the list becomes empty. On failure, show the `Could not save. Please try again.` alert and keep the item. Follow contracts/todos-rest-api.md "Delete" (AC5; FR-008, FR-012)
- [X] T022 [US4] In `todo-cal/src/app/(frontend)/styles.css`, make the delete button at least 44×44px and keep the item row from overflowing at 375px with long titles (AC5; FR-010)

**Checkpoint**: All stories pass on `desktop` and `phone`.

---

## Phase 7: Polish & Cross-Cutting Concerns

- [X] T023 [P] In `todo-cal/tests/e2e/todos.spec.ts`, add tests that run on `desktop` and `phone`:
  - `AC2: no horizontal scroll and 44px touch targets with a long title`: create a 200-character title with no spaces. `document.documentElement.scrollWidth <= clientWidth`, and the `boundingBox()` of the checkbox hit area, `Add` and `Delete "<title>"` is at least 44×44 (FR-010, SC-004).
  - `AC3: markup in a title is shown as plain text`: add `<b>x</b>`. The listitem text equals the literal string and there is no `b` element inside it. (AC2–AC5; FR-010)
- [X] T024 Confirm every test title in `todo-cal/tests/unit/todoTitle.test.ts` and `todo-cal/tests/e2e/todos.spec.ts` starts with `ACn:`, and that AC1–AC6 are each covered at least once (AC6; Constitution I)
- [X] T025 Run the full gate `scripts/checks.sh` from the repo root (install with frozen lockfile, typecheck, lint, unit, Playwright `desktop` + `phone`, secret scan). Fix failures without skipping, deleting or weakening tests. Check that `git status` shows no `.env` or `*.db` files and that `pnpm generate:types` produces no diff (AC1–AC6; Constitution II, IV)
- [X] T026 Walk through the manual scenarios in `specs/001-todo-list/quickstart.md`, including the `curl` server-validation check and the 375px DevTools check (AC1–AC5; SC-001–SC-004)
  - Done headless (approved by the human): the `curl` check against `next start` returned HTTP 400 with `errors[0].data.errors[0].message = "Title is required"`, and `GET /api/todos` then showed `totalDocs: 0`. The manual browser walkthrough (scenarios 1–4 and the 375px DevTools check) is covered by the Playwright `desktop` and `phone` projects. `AC2: no horizontal scroll and 44px touch targets with a long title` also checks for no horizontal scroll at exactly 375px.

---

## Phase 8: Review follow-ups (converge)

- [X] T027 (AC1; Constitution III) Make sure the Payload migration snapshot `todo-cal/src/migrations/20261129_034046_todos.json` is committed next to the `.ts` file. Then verify on a scratch DB with all migrations applied that `pnpm payload migrate:create check` reports no schema changes, and discard that check migration. *Result: the snapshot was already tracked (commit ed7bcdb). Payload reported "No schema changes detected" and created no file.*
- [X] T028 (AC1, optional hardening) Document the `afterError` ValidationError workaround in `specs/001-todo-list/research.md` (cause, why the production build needs it, follow-up to remove it)
- [X] T029 (AC3, AC5; review minors) In `todo-cal/tests/e2e/todos.spec.ts`: make 'AC3: rapid repeated Enter creates only one todo' submit twice in the same tick (`form.requestSubmit()` ×2) and assert exactly one POST, so the `creatingRef` guard is exercised. Escape regex metacharacters in the US4 `item()` helper.

## AC → Task traceability

| AC | Implementation | Unit test | Playwright (desktop + phone) |
|---|---|---|---|
| AC1 | T003, T004, T005, **T006 (migration)**, T007 | T002 | T010 (API validation, trim, default) |
| AC2 | T011, T012, T013 | — | T009, T020 (empty after delete), T023 |
| AC3 | T003, T015, T016 | T002 | T014, T023 |
| AC4 | T018, T019 | — | T017 |
| AC5 | T021, T022 | — | T020 |
| AC6 | T003 | T002 | T009, T014, T017, T020 (+ T024 audit) |

## Dependencies & Execution Order

### Phase dependencies

- **Setup (Phase 1)** comes first.
- **Foundational (Phase 2)** depends on Setup and blocks all stories. Order: T002 → T003 → T004 → T005 → T006 → T007, with T008 parallel to T003–T007.
- **US1 (Phase 3)** depends on Phase 2. It creates `page.tsx` and `TodoList.tsx`, which every later story extends.
- **US2 (Phase 4)** depends on US1 (it extends `TodoList.tsx`).
- **US3 (Phase 5)** and **US4 (Phase 6)** depend on US1. Each one's tests seed data via REST, so they do not need US2. They edit the same files (`TodoList.tsx`, `styles.css`), so run them one after the other: US3 → US4.
- **Polish (Phase 7)** depends on all stories.

### Within each story

The test task comes first and must fail. Then implement in `TodoList.tsx`, then add the CSS. All e2e tests share `todos.spec.ts`, so the test tasks are marked [P] only against the implementation work of *other* files. If two people work in parallel, they should add separate `describe` blocks to avoid conflicts.

### Parallel opportunities

- T002 (unit test) ∥ T008 (e2e helper)
- T009 ∥ T010 (separate describe blocks, written before T011–T013)
- Test-writing for the next story (T014, T017, T020) can start while the previous story's implementation is in progress
- T023 ∥ T024

## Parallel Example: User Story 1

```text
Task: "T009 [US1] e2e AC2 empty state + newest-first in tests/e2e/todos.spec.ts"
Task: "T010 [US1] e2e API AC1 server validation in tests/e2e/todos.spec.ts (separate describe)"
# then sequentially: T011 page.tsx → T012 TodoList.tsx → T013 styles.css
```

## Implementation Strategy

### MVP first (US1 + US2, both P1)

1. Phase 1 → Phase 2. The collection, migration and types are committed together.
2. Phase 3 (US1): the list and empty state. Validate on desktop and phone.
3. Phase 4 (US2): adding todos. **STOP and validate.** This is the minimum useful product.

### Incremental delivery

4. US3 (complete), then validate.
5. US4 (delete), then validate.
6. Polish, then `scripts/checks.sh` green, then commit. The workflow opens the PR.

## Notes

- Out of scope (do not add): editing titles, due dates or calendar (F2), sign-in or per-user data (F4), reminders, sharing, recurring todos, deployment.
- No new dependencies. Use plain CSS, and no UI framework.
- Commit after each phase with a clear message. Never commit `.env` or `*.db`.
