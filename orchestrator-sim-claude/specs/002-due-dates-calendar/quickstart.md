# Quickstart / Validation: Due dates and a month calendar (002)

Run from `todo-cal/` unless noted.

## Prerequisites
- Node 22.23.5, pnpm; `pnpm install`
- `todo-cal/.env` with `PAYLOAD_SECRET` (created by `scripts/checks.sh`, or `cp .env.example .env` and set `PAYLOAD_SECRET=$(openssl rand -hex 32)`)

## Schema (AC1)
```bash
pnpm payload migrate            # applies init, todos and due_date migrations
pnpm generate:types             # Todo now has `dueDate?: string | null`
git status --short src/payload-types.ts src/migrations   # expect no diff (committed up to date)
```
Expected: `todos.due_date` column exists and is nullable; todos created before the migration still list, complete and delete.

## Automated checks
```bash
pnpm typecheck && pnpm lint
pnpm test:unit     # AC6: monthGrid.test.ts (boundaries, Feb 2027/2028, Nov 2026 starts Sunday, year rollover, parseMonth)
                   # AC1: dueDate.test.ts (null/empty ok, real dates only)
pnpm test:e2e      # desktop + phone: todos.spec.ts (AC1, AC2) and calendar.spec.ts (AC3, AC4, AC5, responsive)
../scripts/checks.sh   # from repo root: full gate (must pass)
```

## Manual scenarios (`pnpm dev`, http://localhost:3000)
1. **AC2** Add "Pay rent" with due date 2026-12-01 → list shows `2026-12-01` next to it; both inputs clear. Add "Read book" with no date → no date shown. Reload → same, no day shift.
2. **AC1/FR-002** `curl -s -X POST localhost:3000/api/todos -H 'content-type: application/json' -d '{"title":"x","dueDate":"2026-02-30"}'` → 400 with `Due date must be a valid date (YYYY-MM-DD)`. With `"dueDate":""` → 201 and `dueDate: null`.
3. **AC3** Click `Calendar` → current month, Monday-first headers, month heading. "Pay rent" only in the cell for its date when that month is shown; "Read book" nowhere.
4. **AC4** Open `/calendar?month=2026-12` → December 2026, "Pay rent" on the 1st. Next → URL `?month=2027-01`, "January 2027". Previous twice → `?month=2026-11`. Reload keeps the month. `/calendar?month=2026-13` → current month, no error.
5. **AC5** Today's cell highlighted (`aria-current="date"`) only in the current month. Complete "Pay rent" on `/` → struck through on the calendar.
6. **Responsive** DevTools at 375px on both pages → no horizontal scrollbar, Prev/Next and date input ≥ 44px, long titles wrap in cells.
7. **Time zone** In DevTools → Sensors, set location to a zone far west (e.g. Los Angeles) and far east (Kiritimati); dates in list and calendar don't move.

References: [contracts/calendar-page-ui.md](./contracts/calendar-page-ui.md), [contracts/home-page-ui.md](./contracts/home-page-ui.md), [contracts/todos-rest-api.md](./contracts/todos-rest-api.md), [data-model.md](./data-model.md), [research.md](./research.md).
