# Data Model: F4 user auth and todo ownership

## User (`users`, existing, auth enabled)

| Field | Type | Rules |
|---|---|---|
| `id` | integer | Payload id |
| `email` | email (Payload auth base field) | Required, unique, valid format; trimmed + lowercased by Payload (and by our `beforeValidate` before the duplicate check) |
| `password` | write-only | Required on create; **≥ 8 characters** (new `beforeValidate` hook, FR-005); stored as `hash` + `salt`, never returned |
| `loginAttempts`, `lockUntil` | Payload internal, hidden | Lockout after 5 failures for 10 min (`maxLoginAttempts: 5`, `lockTime: 600000`) |
| `sessions` | Payload internal (`users_sessions`, exists since init) | One row per sign-in; removed on sign-out |
| `createdAt`, `updatedAt` | date | Payload |

**Auth config**: `tokenExpiration: 604800` (7 days), `useSessions` default (true), cookie `SameSite=Lax`, HTTP-only (Payload default).

**Access** (research R6):

| Operation | Rule |
|---|---|
| create | anyone (open sign-up) |
| read / update / delete | signed in and `id = req.user.id` |
| admin panel | any signed-in user |

**Schema change**: none in the database (auth options and hooks only). `payload-types.ts` unchanged for `User`.

## Todo (`todos`, extended)

| Field | Type | Rules |
|---|---|---|
| `title`, `completed`, `dueDate` | unchanged (F1/F2) | unchanged |
| **`owner`** (new) | relationship → `users`, single, indexed | DB column `owner_id` **nullable** (FK to `users.id`). Application-required: `validate` rejects empty with "Owner is required". Value always assigned by a field `beforeValidate` hook: create → `req.user.id`; update → existing owner. Client-supplied values are ignored. Admin: read-only, sidebar |

**Access** (research R6):

| Operation | Rule |
|---|---|
| create | signed in |
| read / update / delete | signed in and `owner = req.user.id` (`NULL` owner matches no one) |

**States of `owner`**

```text
(pre-F4 row) NULL ──────────────── stays NULL forever, invisible to all
create by user U ──► U ──(any update)──► U          (never changes)
U deletes own account ──► NULL (FK set null) or dangling id → invisible to all
```

## Migration

`pnpm payload migrate:create todos_owner` → adds `owner_id integer REFERENCES users(id) ON DELETE set null` and index `todos_owner_idx` to `todos`; existing rows get `NULL`. Payload's generated SQLite migration may rebuild the table (`__new_todos` copy) — acceptable as long as all existing columns/rows are copied; the builder must read the generated file and confirm no row is dropped or assigned. Commit the `.ts` and `.json` together with `src/migrations/index.ts` and regenerated `src/payload-types.ts` (`owner?: (number | null) | User`).

## Derived / view data

- `CalendarTodo` (F2) unchanged; the page query now passes `user` + `overrideAccess: false`.
- `SiteHeader` prop `userEmail: string | null` (from the layout's session lookup).
- Auth form state: `{ error: string | null; email: string }` (password never echoed back).
