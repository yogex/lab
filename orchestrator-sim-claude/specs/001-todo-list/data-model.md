# Data Model: Todo list (001)

## Todo (Payload collection `todos`)

| Field | Type (Payload) | Constraints | Notes |
|---|---|---|---|
| `id` | auto (integer) | primary key, auto-increment | Tie-breaker for ordering |
| `title` | `text` | `required: true`, `maxLength: 200`; trimmed by `beforeValidate` hook; `validate` = `validateTodoTitle` | Stored trimmed; 1–200 chars |
| `completed` | `checkbox` | `defaultValue: false` | Toggled both ways |
| `createdAt` | auto (date) | set by Payload | Primary ordering key (desc) |
| `updatedAt` | auto (date) | set by Payload | Unused by UI |

- Admin: `useAsTitle: 'title'`, `defaultColumns: ['title', 'completed', 'createdAt']`.
- Access (FR-009): `read`, `create`, `update`, `delete` all `() => true` until F4.
- Relationships: none (not linked to `users` in this feature).
- Default list order: `sort: ['-createdAt', '-id']`.

## Validation rule (`src/lib/todoTitle.ts`)

`validateTodoTitle(value: unknown): true | string`

| Input (after `normalizeTodoTitle` trim) | Result |
|---|---|
| non-string, `''`, whitespace-only | `'Title is required'` |
| length 1–200 | `true` |
| length ≥ 201 | `'Title must be 200 characters max'` |

`normalizeTodoTitle(value: unknown): string` → `typeof value === 'string' ? value.trim() : ''`.

## State transitions

```text
(none) --create(title)--> {completed:false}
{completed:false} --PATCH completed=true--> {completed:true}
{completed:true}  --PATCH completed=false--> {completed:false}
any --DELETE--> (gone)
```

Completing does not change ordering (ordering is by `createdAt`, `id`).

## Storage (migration)

Generated migration creates table `todos` (`id` integer PK, `title` text NOT NULL, `completed` integer DEFAULT false, `updated_at`/`created_at` text NOT NULL with defaults, indexes on `updated_at`, `created_at`) and adds `todos_id` to `payload_locked_documents_rels` — all produced by `pnpm payload migrate:create todos`, not hand-written.
