# Contract: Todos REST API — changes for F2

Base: `/api/todos` (Payload-generated, open access until F4). Everything in [F1's contract](../../001-todo-list/contracts/todos-rest-api.md) still holds; this file lists only what F2 adds.

## Todo shape
```ts
{ id: number; title: string; completed?: boolean | null; dueDate?: string | null; createdAt: string; updatedAt: string }
```
`dueDate` is a calendar date `YYYY-MM-DD` or `null`. It is returned exactly as stored (no time, no zone).

## Create — `POST /api/todos`
Body: `{ "title": string, "dueDate"?: string | null }`
- `dueDate` omitted, `null` or `""` → saved as `null` → 201, `doc.dueDate === null`.
- `dueDate: "2026-12-01"` → 201, `doc.dueDate === "2026-12-01"`.
- `dueDate` not a real `YYYY-MM-DD` date (e.g. `"2026-02-30"`, `"2026-13-01"`, `"12/01/2026"`, `"2026-12-01T00:00:00Z"`, `42`) → 400:
  `{ errors: [{ name: "ValidationError", data: { errors: [{ path: "dueDate", message: "Due date must be a valid date (YYYY-MM-DD)" }] } }] }`
  No record is created.
- Title rules from F1 unchanged; if both are invalid, both field errors may be listed.

## Update — `PATCH /api/todos/:id`
Body may include `dueDate` under the same rules (not used by the UI in F2). `{ "completed": boolean }` alone leaves `dueDate` unchanged.

## List with due dates (used by tests; the calendar page uses the Local API equivalent)
`GET /api/todos?where[dueDate][exists]=true&sort=dueDate,createdAt,id&limit=0`
→ 200 `{ docs: Todo[] }` with only todos that have a due date.

## Test helper change
`tests/e2e/helpers/todos.ts` `createTodo(request, title, extra?: { dueDate?: string | null; completed?: boolean })` posts `{ title, ...extra }` (and PATCHes `completed` if Payload ignores it on create).
