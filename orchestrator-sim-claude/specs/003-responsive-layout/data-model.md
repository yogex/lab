# Data model: Responsive layout (F3)

**No schema change** (FR-011). No migration, no `payload-types.ts` regeneration, no new collection or field, no access-control change.

## Todo (existing, unchanged)

| Field | Type | Notes |
|---|---|---|
| `id` | number | Payload id |
| `title` | text, required | plain text; may be up to 200 chars with no spaces |
| `completed` | checkbox | struck through in the list, calendar cells and day panel |
| `dueDate` | text `YYYY-MM-DD` \| null | F2; places the todo on one calendar day |

`/calendar` keeps passing `CalendarTodo = { id, title, completed, dueDate }` to the client.

## View state (URL only, not stored)

| Name | Source | Valid values | Invalid/missing |
|---|---|---|---|
| Shown month | `?month=YYYY-MM` (F2) | `parseMonth` succeeds | current month in browser zone (F2) |
| Selected day | `?day=YYYY-MM-DD` (F3) | `isRealIsoDate(day)` **and** `monthOf(day)` = shown month | no selection: no panel, no `aria-current="true"`, no error |

Derived per selected day: the todos with `dueDate === day`, in the existing order (dueDate, createdAt, id), and their count.

Transitions: activating an in-month day link → `?month=<shown>&day=<that day>`; Previous/Next → `?month=<±1>` (selection dropped); header links → `/` or `/calendar` (selection dropped).
