# Research: Todo list (001)

No `NEEDS CLARIFICATION` items remained in the Technical Context: the stack is fixed by the constitution and AGENTS.md, and the spec's Clarifications session resolved the open product questions. Decisions below cover how to apply the stack.

## R1. Where the title rule lives

- **Decision**: One pure module `src/lib/todoTitle.ts` exporting `TODO_TITLE_MAX = 200`, `normalizeTodoTitle(v: unknown): string` (trims strings, otherwise `''`), and `validateTodoTitle(v: unknown): true | string`. Used by the Payload field `validate` and by the client form.
- **Rationale**: FR-002 requires a reusable, independently unit-testable rule enforced on the server; sharing it guarantees the browser and server messages match (clarification Q1).
- **Alternatives**: Only Payload's built-in `required` + `maxLength` (rejected: whitespace-only titles pass `required`, and it can't be imported by the client cleanly); a Zod schema (rejected: new dependency for one rule).

## R2. Trimming

- **Decision**: Field-level `hooks.beforeValidate` on `title` returns `normalizeTodoTitle(value)` so stored titles are trimmed and validation sees the trimmed value. Client also trims before sending.
- **Rationale**: Payload runs `beforeValidate` field hooks before `validate`, so a 200-char title with surrounding spaces is accepted and stored trimmed (spec edge case).
- **Alternatives**: Trim only in the client (rejected: direct API calls would bypass it, SC-003).

## R3. Reading vs. mutating

- **Decision**: Server component `page.tsx` reads with the Local API (`getPayload({ config })`); the client component mutates through REST (`POST /api/todos`, `PATCH /api/todos/:id`, `DELETE /api/todos/:id`) with `fetch`.
- **Rationale**: Constitution III ("Local API in server code, REST API from the browser"). Avoids a full reload (AC3) without server actions.
- **Alternatives**: Next.js Server Actions calling the Local API (rejected: contradicts III's REST-from-browser rule); `router.refresh()` after each mutation (rejected: extra round trip; local state from the confirmed response is enough).

## R4. Ordering with tie-breaker

- **Decision**: `sort: ['-createdAt', '-id']` (Payload v3 accepts an array of sort fields).
- **Rationale**: Clarification Q3. `createdAt` has millisecond resolution in SQLite (`strftime('%Y-%m-%dT%H:%M:%fZ')`); `id` is an auto-increment integer.
- **Alternatives**: Sort by `-id` only (rejected: spec says creation time first).

## R5. Non-optimistic updates

- **Decision**: Each mutation awaits the response; on `ok`, apply `json.doc` to state; otherwise show an error alert. The control is `disabled` during the request.
- **Rationale**: Clarification Q2, FR-012; prevents duplicates from repeated Enter presses.
- **Alternatives**: `useOptimistic` (rejected by clarification).

## R6. Access control

- **Decision**: `access: { read: () => true, create: () => true, update: () => true, delete: () => true }` with a comment referencing F4.
- **Rationale**: Constitution V requires explicit `access`; FR-009 allows anonymous full access until sign-in exists. Payload's default would require a logged-in user, which would break the anonymous REST calls.

## R7. Strike-through and plain-text rendering

- **Decision**: `<li data-completed>` with the title in a `<span className="todo-title">`; CSS `text-decoration: line-through` when completed. Titles are rendered as React text children (auto-escaped). `overflow-wrap: anywhere` for long titles.
- **Rationale**: AC4 visible strike-through that Playwright can assert via `toHaveCSS('text-decoration-line', 'line-through')`; spec edge cases on markup and wrapping.

## R8. E2E test isolation

- **Decision**: `beforeEach` clears todos via REST bulk delete (`DELETE /api/todos?where[id][exists]=true`) using Playwright's `request` fixture; tests run serially (`workers: 1`, already configured).
- **Rationale**: The e2e DB is shared across `desktop` and `phone` projects within one server run; deterministic empty state and order are needed for AC2.
- **Alternatives**: Unique titles per test without clearing (rejected: empty-state test needs an empty DB).

## R9. Migration

- **Decision**: After adding the collection, run `pnpm payload migrate:create todos` (with a scratch `DATABASE_URL` that has run the init migration) and commit the generated `.ts`, `.json` and updated `index.ts`; then `pnpm generate:types`.
- **Rationale**: Constitution III / AGENTS.md: `next start` does not create tables; `scripts/e2e-server.sh` runs `payload migrate` on a fresh DB, so the migration is exercised by every e2e run.

## R10. `afterError` hook that restores ValidationError details (workaround)

- **Symptom**: In the production build (`next build` + `next start`), a REST create or update whose title is invalid returns 400 without the field-level `data.errors` (e.g. "Title is required"). In `next dev` and the Local API, the full shape is returned.
- **Cause (suspected, not confirmed)**: `payload/dist/utilities/formatErrors.js` recognises Payload errors with `incoming instanceof ValidationError`. In the production server bundle, the `ValidationError` thrown by field validation and the one `formatErrors` imports appear to come from different module instances, which happens when Next bundles parts of `payload` into separate chunks. The `instanceof` check then fails, the error falls through to the generic `{ errors: [{ message }] }` branch, and `data` is lost.
- **Decision**: A collection-level `hooks.afterError` in `src/collections/Todos.ts` acts only when `error.name === 'ValidationError'` and `error.data` is present. It returns the documented response `{ errors: [{ name, data, message }] }` with the error's status (400). It exposes nothing beyond what Payload itself would return, and leaves every other error alone.
- **Rationale**: AC1/AC3 require the server to reject bad titles with a visible message, and the contract (`contracts/`) documents the field-error shape. The e2e tests run against the production build, so they need it.
- **Follow-up**: Find the root cause (e.g. check whether `payload` should be in `serverExternalPackages`, or whether `withPayload` already handles this in a newer version). Then remove the hook and confirm that the AC1 server-validation e2e tests still pass without it. Track this before or during F2.
