# Contract: Todos REST API (Payload-generated)

Base: `/api/todos`. JSON in/out. No auth required (FR-009, until F4). The browser uses only these calls.

## List — `GET /api/todos?sort=-createdAt,-id&limit=0`
200 → `{ docs: Todo[], totalDocs, ... }`. (The home page uses the Local API equivalent server-side; REST list is used by tests only.)

## Create — `POST /api/todos`
Body: `{ "title": string }` (`completed` omitted → `false`).
- 201 → `{ doc: Todo, message }` with `doc.title` trimmed.
- 400 when title empty/whitespace/>200 after trim →
  `{ errors: [{ name: "ValidationError", data: { errors: [{ path: "title", message: "Title is required" | "Title must be 200 characters max" }] } }] }`
  No record is created.

## Update — `PATCH /api/todos/:id`
Body: `{ "completed": boolean }`.
- 200 → `{ doc: Todo, message }`
- 404 if id unknown.

## Delete — `DELETE /api/todos/:id`
- 200 → `{ doc: Todo, message }`
- 404 if id unknown.

## Bulk delete (test setup only) — `DELETE /api/todos?where[id][exists]=true`
200 → `{ docs: Todo[], errors: [] }`.

## Todo shape
```ts
{ id: number; title: string; completed?: boolean | null; createdAt: string; updatedAt: string }
```
(Exact type comes from regenerated `src/payload-types.ts`.)

## Client error handling
Any non-2xx or network error: show a `role="alert"` message; for 400 prefer the first `data.errors[].message`; do not change list state.
