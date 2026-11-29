# Data Model: Due dates and a month calendar view

## Todo (Payload collection `todos`, extended from F1)

| Field | Type (Payload) | SQLite column | Required | Default | Notes |
|---|---|---|---|---|---|
| `id` | auto | `id integer PK` | yes | auto | unchanged |
| `title` | `text`, max 200 | `title text NOT NULL` | yes | — | unchanged (F1 trim + validate) |
| `completed` | `checkbox` | `completed integer` | no | `false` | unchanged |
| **`dueDate`** | **`text`** | **`due_date text` (nullable)** | **no** | **`null`** | **NEW (AC1).** Calendar date `YYYY-MM-DD`, no time, no zone (research R1) |
| `createdAt` / `updatedAt` | auto | `created_at` / `updated_at` | yes | now | unchanged |

### `dueDate` rules (FR-001, FR-002)

- Normalise (field `beforeValidate`): `undefined`, `null`, `''` or whitespace-only → `null`. Strings are trimmed.
- Validate (field `validate` → `validateDueDate` in `src/lib/dueDate.ts`):
  - `null` → valid ("no due date").
  - String matching `^\d{4}-\d{2}-\d{2}$` **and** a real calendar date (month 01–12, day 1..daysInMonth, leap years per Gregorian rule) → valid.
  - Anything else (non-string, `2026-02-30`, `2026-13-01`, `2026-1-5`, `12/01/2026`, a full timestamp) → message `Due date must be a valid date (YYYY-MM-DD)`; request fails with 400 and nothing is saved.
- Existing rows: column is nullable, so all pre-F2 todos read as `dueDate: null` (AC1).
- Set only on create in the UI (editing is out of scope); the REST API's PATCH accepts it under the same rules.
- Access: unchanged open rules from F1 (FR-015). No new access path.

### Generated type (`src/payload-types.ts`)

```ts
export interface Todo {
  id: number
  title: string
  completed?: boolean | null
  dueDate?: string | null // NEW
  updatedAt: string
  createdAt: string
}
```

### Migration

`pnpm payload migrate:create due_date` → `src/migrations/<timestamp>_due_date.{ts,json}`, `index.ts` updated. Up adds the nullable `due_date text` column; down removes it. Committed with the schema change.

## Calendar month (derived, not stored)

`YearMonth = { year: number; month: number /* 1–12 */ }`, written `YYYY-MM` in the URL (`?month=2026-12`).

- `parseMonth(param)` → `YearMonth | null`. Valid only for `^\d{4}-(0[1-9]|1[0-2])$` with year ≥ 1. Invalid/missing → `null` → caller uses the browser's current month.
- `addMonths(ym, ±1)` handles year rollover (Dec → Jan of next year, Jan → Dec of previous year).

## Calendar grid (derived)

`buildMonthGrid(ym): CalendarDay[][]`

```ts
type CalendarDay = { date: string /* YYYY-MM-DD */; day: number; inMonth: boolean }
```

Invariants (unit-tested, AC6):

1. Every week has exactly 7 days; index 0 is Monday, 6 is Sunday.
2. The first day of the grid is the Monday on or before the 1st; the last is the Sunday on or after the last day of the month.
3. Days are consecutive with no gaps or repeats, including across month and year boundaries.
4. Number of `inMonth` days equals the days in the month (28/29/30/31); 4 ≤ weeks ≤ 6.
5. Result is independent of the process time zone (UTC arithmetic).

Reference cases: November 2026 (1st is a Sunday) → 6 leading October days, 6 weeks; February 2027 (1st is a Monday, 28 days) → exactly 4 weeks, no adjacent days; February 2028 → 29 in-month days; December 2026 → trailing days are `2027-01-01…`.

## Cell contents (derived in `CalendarView`)

- Todos grouped by `dueDate` (`Map<string, Todo[]>`), order within a cell: `createdAt` ascending, then `id`.
- An in-month cell shows the todos for its `date`. An adjacent-month cell (`inMonth: false`) shows no todos, so each todo appears in at most one cell of any grid and in exactly one when its month is shown.
- Today (`YYYY-MM-DD` from the browser's local date) marks at most one cell, and only if that cell is in-month.
