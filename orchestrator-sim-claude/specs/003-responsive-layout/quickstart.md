# Quickstart: validate F3 (responsive layout + journeys)

## Prerequisites

- Node 22.23.5, pnpm. From `todo-cal/`: `pnpm install`.
- `todo-cal/.env` with `PAYLOAD_SECRET` (created by `scripts/checks.sh`, or `echo "PAYLOAD_SECRET=$(openssl rand -hex 32)" > .env`).
- No migration to run: F3 has no schema change ([data-model.md](./data-model.md)).

## Automated checks (the gate)

```bash
cd todo-cal
pnpm typecheck && pnpm lint
pnpm test:unit                 # nav.test.ts (AC1), dayPanel.test.ts (AC2) + F1/F2 suites
pnpm test:e2e                  # desktop + phone projects
pnpm exec playwright test tests/e2e/journey.spec.ts tests/e2e/layout.spec.ts   # F3 only
cd .. && scripts/checks.sh     # full gate (CI adds PW_WEBKIT=1 → phone-webkit)
```

Expected: all green in `desktop` and `phone`; every F3 test title starts with `AC1:`–`AC5:`; F1/F2 suites pass with only the documented update in [research.md R12](./research.md).

## Manual scenarios (`pnpm dev`, http://localhost:3000)

1. **Header (AC1)**: open `/`, `/calendar`, `/calendar?month=2026-12`. Same header with `Todos` and `Calendar`; the current one is marked. Each link reaches its page.
2. **Phone width (AC2, AC3)**: DevTools device toolbar at 375×812.
   - Add a todo with a 200-char unbroken title and a due date this month → `/` does not scroll sideways.
   - Add two more todos on the same day → on `/calendar` that cell shows `3`, no titles; seven columns visible; no sideways scroll.
   - Tap the day → URL becomes `/calendar?month=YYYY-MM&day=YYYY-MM-DD`; the panel "Todos on …" lists all three in full; completed ones struck through.
   - Tap an empty day → "No todos on this day."; tap Next → URL has no `day=`, no panel.
   - Open `/calendar?month=2026-11&day=2026-12-01` and `…&day=abc` → no panel, no error.
3. **Desktop (AC2)**: at ≥ 600px the cells show titles as in F2; clicking a day opens the same panel.
4. **Journey (AC4)**: add "Journey todo" due this month → visible in the list and on the calendar (panel; title in cell at desktop, `1` at phone); tick it → struck through in list and panel; delete it → gone from list, cell has no title/count, panel says empty. Move between pages with the header only.

Contracts: [shared header](./contracts/shared-header-ui.md), [calendar page](./contracts/calendar-page-ui.md), [home page](./contracts/home-page-ui.md).
