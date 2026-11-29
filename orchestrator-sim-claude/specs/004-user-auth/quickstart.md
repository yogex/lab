# Quickstart: validating F4 (user auth, per-user todos)

## Prerequisites

- Node 22.23.5, pnpm; from `todo-cal/`: `pnpm install`.
- `todo-cal/.env` with a random `PAYLOAD_SECRET` (created by `scripts/checks.sh`, or `printf 'PAYLOAD_SECRET=%s\nDATABASE_URL=file:./data/dev.db\n' "$(openssl rand -hex 32)" > .env`).

## Gating checks

```bash
scripts/checks.sh            # from repo root: install, typecheck, lint, unit, e2e, secrets
```

Expected: all `pass`. Individually (from `todo-cal/`): `pnpm typecheck`, `pnpm lint`, `pnpm test:unit`, `pnpm test:e2e`; in CI also `PW_WEBKIT=1 pnpm test:e2e`.

## Schema

```bash
pnpm payload migrate:create todos_owner   # once, after adding the owner field
pnpm generate:types && pnpm generate:importmap
pnpm payload migrate                       # on a DB that already has F1–F3 todos
```

Expected: old todos remain in `todos` with `owner_id` NULL; app shows them to nobody. See [data-model.md](./data-model.md#migration).

## Manual scenarios (`pnpm dev`, http://localhost:3000)

| # | Steps | Expected | AC |
|---|---|---|---|
| 1 | Open `/` in a fresh browser | Redirect to `/sign-in?next=%2F` | AC2 |
| 2 | Open `/calendar?month=2026-12`, then "Create account", sign up `a@example.test` / 8+ chars | Lands on `/calendar?month=2026-12` | AC1, AC2 |
| 3 | Sign out, sign up again with ` A@Example.test ` | "An account with this email already exists." | AC1 |
| 4 | Sign in with wrong password; then with `nobody@example.test`; then 6× wrong + correct | Same "Email or password is incorrect." every time | AC1 |
| 5 | As A add "A1" (due date this month); in a private window sign up B and add "B1" | Each sees only own todo on `/` and `/calendar` (cell + day panel) | AC6 |
| 6 | As B: `curl` the REST calls from [contracts/rest-api.md](./contracts/rest-api.md) with B's cookie against A's todo id | 404/403, A's todo unchanged | AC4, AC5 |
| 7 | As A: `POST /api/todos` with `owner: <B id>` | Created with owner A | AC3 |
| 8 | Sign out; reuse the old cookie on `GET /api/todos` | No todos (403 or empty) | AC1 |

## Automated tests that prove each AC

| AC | Tests |
|---|---|
| AC1 | `tests/e2e/auth.spec.ts`; `tests/unit/authForm.test.ts`, `tests/unit/authMessages.test.ts` |
| AC2 | `tests/e2e/auth.spec.ts` (gating, redirect-back, signed-in redirect); `tests/unit/authForm.test.ts` (`safeNextPath`) |
| AC3 | `tests/e2e/access-api.spec.ts` (owner from session, ignored client owner, owner immutable, ownerless seed invisible); `tests/unit/owner.test.ts` |
| AC4 | `tests/e2e/access-api.spec.ts` (anon + cross-user); `tests/unit/access.test.ts` |
| AC5 | `tests/e2e/access-api.spec.ts` (B list/read/update/delete A's todo, bulk ops) |
| AC6 | `tests/e2e/two-users.spec.ts` (desktop, phone, phone-webkit in CI) |

Existing F1–F3 specs must still pass; their only change is importing `test`/`expect` from `./fixtures` (signed-in fresh user per test).
