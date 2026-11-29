# Quickstart / Validation: Todo list (001)

Run from `todo-cal/` unless noted.

## Prerequisites
- Node 22.23.5, pnpm; `pnpm install`
- `todo-cal/.env` with `PAYLOAD_SECRET` (created by `scripts/checks.sh`, or `cp .env.example .env` and set `PAYLOAD_SECRET=$(openssl rand -hex 32)`)

## Schema
```bash
pnpm payload migrate            # applies init + todos migrations to data/app.db
pnpm generate:types             # src/payload-types.ts contains interface Todo
```
Expected: table `todos` exists; `git status` shows no diff in `payload-types.ts` after regeneration (proves it was committed up to date).

## Automated checks
```bash
pnpm typecheck && pnpm lint
pnpm test:unit                  # AC6: todoTitle.test.ts — empty, whitespace, 200 ok, 201 rejected, trimming
pnpm test:e2e                   # todos.spec.ts on desktop + phone: AC2, AC3, AC4, AC5
../scripts/checks.sh            # from repo root: full gate (must pass)
```

## Manual scenarios (`pnpm dev`, open http://localhost:3000)
1. **AC2** Empty DB → "No todos yet." shown. Add "A" then "B" → "B" above "A".
2. **AC3** Type "Buy milk" + Enter → appears on top, no navigation, input cleared. Click Add with "   " → "Title is required". Paste 201 chars → "Title must be 200 characters max", nothing added.
3. **AC4** Tick "Buy milk" → struck through; reload → still ticked/struck; untick + reload → normal.
4. **AC5** Delete "A" → gone, "B" stays; reload → still gone; delete last → empty state.
5. **Server validation (SC-003)**: `curl -s -X POST localhost:3000/api/todos -H 'content-type: application/json' -d '{"title":"   "}'` → HTTP 400 with "Title is required"; no todo created.
6. **Responsive**: DevTools at 375px → no horizontal scrollbar; controls ≥ 44px.

See [contracts/home-page-ui.md](./contracts/home-page-ui.md) and [contracts/todos-rest-api.md](./contracts/todos-rest-api.md) for exact names and responses, and [data-model.md](./data-model.md) for field rules.
