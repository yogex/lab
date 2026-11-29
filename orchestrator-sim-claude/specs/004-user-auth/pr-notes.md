# PR notes: F4 user auth (issue #8)

## For the human owner

- **Risk tier: high. Do not auto-merge.** A human reviews and merges.
- **Sessions last 7 days** (`tokenExpiration: 604800`) with server-side sessions on. Sign-out deletes the session row, so a copied old token stops working.
- **Lockout**: 5 failed sign-ins lock the account for 10 minutes. The locked response looks the same as a wrong password, both in the UI and on `POST /api/users/login` (401 `Email or password is incorrect.`).
- **`/admin` is open to every signed-in account**, including self-registered ones (spec clarification). Access rules still apply there: a user sees only their own todos and their own user record, and `owner` is read-only.
- **Unknown-email timing residual** (research R3): Payload does not hash a password for an unknown email, so that response comes back slightly faster than a wrong password. The message and status are identical. AC1 does not require equal timing.
- **`COOKIE_SECURE` opt-out**: under `NODE_ENV=production` the session cookie is `Secure` unless `COOKIE_SECURE=0`. Only `scripts/e2e-server.sh` sets it (plain `http://localhost:3100`). Deployment is out of scope.
- **Migration `20261129_092419_todos_owner`** adds nullable `todos.owner_id` (FK `users(id)`, `ON DELETE set null`) and index `todos_owner_idx`. Existing todos are kept with no owner, so nobody can see them. This was checked by migrating a DB that held F1–F3 rows. `src/payload-types.ts` is regenerated, and the import map did not change.

## Verification

- `scripts/checks.sh`: install, typecheck, lint, unit (70 tests), e2e (236 tests: `desktop` + `phone`) and secrets all pass.
- `phone-webkit` was not run locally because WebKit is not installed in the build container. CI runs it with `PW_WEBKIT=1`.
- Every access rule is enforced in Payload `access` functions on the server and tested through the REST API (`tests/e2e/access-api.spec.ts`), per the approval note.
- T045 `/admin` check: a scripted headless Playwright run against the production build, not a manual walkthrough. Results: user A's todo list and users list show only A (not B, not the ownerless seed). A cannot open B's todo. `owner` is disabled in the edit view. A todo created through the admin form gets owner A.
- T046 quickstart manual scenarios 1–8 were not walked through by hand (no headed browser). Each scenario is covered by an automated test: 1, 2 → `F4 page gating`; 3, 4 → `F4 sign-up and sign-in`; 5 → `F4 two users`; 6, 7 → `F4 todos REST access`; 8 → `AC1: sign out clears the session…`.
- The F1–F3 e2e specs changed only their import lines (`test`/`expect` now come from `./fixtures`, one fresh signed-in user per test).
