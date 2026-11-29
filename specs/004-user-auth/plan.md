# Implementation Plan: Sign-in with Payload users; each user sees only their own todos

**Branch**: `claude/f4-auth` | **Date**: 2026-11-29 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/004-user-auth/spec.md` (GitHub issue #8, risk tier **high** — human merges)

## Summary

Use Payload's existing `users` auth collection for accounts. Sign-up, sign-in and sign-out are Next.js server actions over the Local API (`payload.create` + `login`/`logout` from `@payloadcms/next/auth`), which set/clear Payload's HTTP-only `payload-token` cookie (7-day expiry, DB sessions so sign-out invalidates the token). Every sign-in failure (wrong password, unknown email, locked) maps to one message, and a `users` `afterError` hook makes direct REST login failures identical too. `/` and `/calendar` look up the session on the server, redirect signed-out visitors to `/sign-in?next=…` (safe relative paths only), and query todos with `user` + `overrideAccess: false`. `todos` gains a nullable-in-DB but application-required `owner` relationship, always set by a server hook from `req.user` (client value ignored, never changeable), plus a migration; old rows stay ownerless and invisible. Collection `access` on `todos` and `users` limits read/update/delete to the requester's own records. Pure helpers (validation, error mapping, `safeNextPath`, access functions, owner resolution) get Vitest tests; Playwright adds auth, REST-access and two-user journeys, and existing specs switch to a signed-in fixture.

## Technical Context

**Language/Version**: TypeScript 5.7 (strict), Node 22.23.5

**Primary Dependencies**: Next.js 16.4 (App Router, server actions, `next/headers`), React 19.2 (`useActionState`), Payload CMS 3.94.2 (`payload`, `@payloadcms/next/auth`). No new dependencies.

**Storage**: SQLite via `@payloadcms/db-sqlite`; one migration (`todos.owner_id` nullable FK + index)

**Testing**: Vitest 4 (`tests/unit/*.test.ts`); Playwright 1.63 (`desktop`, `phone`, CI `phone-webkit`), shared signed-in fixture, `browser.newContext()` / `playwright.request.newContext()` for multiple users

**Target Platform**: Modern desktop and mobile browsers; Node server (`next start` over http on port 3100 for e2e)

**Project Type**: Web application (single Next.js app with embedded Payload) in `todo-cal/`

**Performance Goals**: One extra `payload.auth` lookup per page render; no perceptible change

**Constraints**: Access enforced in Payload `access` (not only UI); identical sign-in failure responses; no open redirect; no committed credentials (users generated at test time); existing F1–F3 assertions unchanged; 375px/44px rules for new controls

**Scale/Scope**: 2 new pages, 1 shared form, 3 server actions, 2 collections changed, 1 migration, 4 new unit files, 3 new e2e specs, 1 fixture

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | How this plan complies | Status |
|---|---|---|
| I. ACs drive everything | AC1–AC6 restated in spec; each test titled `ACn: …`; no password reset, OAuth, roles, sharing, email verification | PASS |
| II. Tests are the gate | Unit: `authForm`, `authMessages`, `access`, `owner`. E2E (desktop + phone + CI webkit): `auth.spec.ts` (AC1, AC2), `access-api.spec.ts` (AC3–AC5), `two-users.spec.ts` (AC6). F1–F3 specs change only their `test` import to the signed-in fixture (FR-017); no skip/delete/weaken | PASS |
| III. Payload is the backend | Uses `users` auth; Local API in server code (pages, server actions); REST from browser (`TodoList`); migration `todos_owner` + regenerated types/import map; no new DB/ORM | PASS |
| IV. Secrets out of git | Test users/passwords generated at runtime; `PAYLOAD_SECRET` stays in `.env`; seed id file under gitignored `data/` | PASS |
| V. Access is explicit | `Todos.access` and new explicit `Users.access` (owner/self only); tested through REST in `access-api.spec.ts` | PASS |
| VI. Simple & responsive | Plain server/client components + `styles.css`; auth forms single column; Sign out button and form buttons ≥ 44px; email wraps at 375px | PASS |

**Post-design re-check (after Phase 1)**: PASS. No new dependencies; one migration; access in collections; tests mapped per AC (quickstart table). Open items for the human owner (from spec clarifications, not blockers): 7-day sessions, `/admin` open to self-registered accounts, response-timing difference for unknown emails (research R3).

## Project Structure

### Documentation (this feature)

```text
specs/004-user-auth/
├── plan.md              # This file
├── research.md          # Phase 0 (R1–R11)
├── data-model.md        # Phase 1
├── quickstart.md        # Phase 1
├── contracts/
│   ├── rest-api.md      # /api/users, /api/todos status/visibility contract
│   └── auth-pages-ui.md # sign-in/up pages, gating, header, expiry message
├── checklists/requirements.md
└── tasks.md             # Phase 2 (/speckit-tasks — not created here)
```

### Source Code (`todo-cal/`)

```text
todo-cal/
├── scripts/
│   ├── e2e-server.sh                    # UPDATED: run seed-ownerless after migrate; export COOKIE_SECURE=0 (if R2 env used)
│   └── seed-ownerless.ts                # NEW: payload.db.create ownerless todo → data/e2e-ownerless.json
├── src/
│   ├── access/
│   │   ├── todos.ts                     # NEW: signedIn, ownTodos
│   │   └── users.ts                     # NEW: anyone, selfOnly, signedIn
│   ├── collections/
│   │   ├── Todos.ts                     # UPDATED: access, owner field (hook + validate), admin columns
│   │   └── Users.ts                     # UPDATED: auth options, access, beforeValidate (email/password), afterError
│   ├── lib/
│   │   ├── authForm.ts                  # NEW: normalizeEmail, validateEmail/Password, validateSignUp/SignIn, safeNextPath
│   │   ├── authMessages.ts              # NEW: message constants, signInErrorMessage(), signUpErrorMessage(err)
│   │   ├── owner.ts                     # NEW: relationId(), resolveOwner()
│   │   └── session.ts                   # NEW (server-only): getSessionUser(), requireUser(nextPath)
│   ├── migrations/
│   │   ├── 2026…_todos_owner.ts/.json   # NEW (generated)
│   │   └── index.ts                     # UPDATED (generated)
│   ├── payload-types.ts                 # REGENERATED
│   └── app/(frontend)/
│       ├── layout.tsx                   # UPDATED: async; passes userEmail to SiteHeader
│       ├── SiteHeader.tsx               # UPDATED: nav + email + Sign out when signed in; name only when signed out
│       ├── page.tsx                     # UPDATED: requireUser('/'); find with user, overrideAccess:false
│       ├── TodoList.tsx                 # UPDATED: 401/403 → session-ended message
│       ├── calendar/page.tsx            # UPDATED: requireUser(path+query); find with user, overrideAccess:false
│       ├── (auth)/
│       │   ├── actions.ts               # NEW: 'use server' signIn, signUp, signOut
│       │   ├── AuthForm.tsx             # NEW: 'use client' shared form (useActionState)
│       │   ├── sign-in/page.tsx         # NEW
│       │   └── sign-up/page.tsx         # NEW
│       └── styles.css                   # UPDATED: .auth-form, .site-user, sign-out button
└── tests/
    ├── unit/
    │   ├── authForm.test.ts             # NEW: AC1, AC2
    │   ├── authMessages.test.ts         # NEW: AC1
    │   ├── access.test.ts               # NEW: AC4
    │   └── owner.test.ts                # NEW: AC3
    └── e2e/
        ├── fixtures.ts                  # NEW: signed-in fresh user per test; request = context.request
        ├── helpers/auth.ts              # NEW: newCredentials, signUpViaApi, signInViaUi, newUserContext
        ├── auth.spec.ts                 # NEW: AC1, AC2
        ├── access-api.spec.ts           # NEW: AC3, AC4, AC5
        ├── two-users.spec.ts            # NEW: AC6
        └── todos/calendar/layout/journey/smoke.spec.ts  # UPDATED: import from ./fixtures only
```

**Structure Decision**: Same single Next.js + Payload app. Access rules live in `src/access/` as pure functions used by the collections (testable without Payload); auth UI in a `(auth)` route group under `(frontend)` so it shares the layout/header; server-only session helper in `src/lib/session.ts`.

## Design Notes

- **Order of work** (each step keeps checks green): (1) `owner` field + access + migration + types, together with the e2e fixture and import changes (otherwise F1–F3 e2e breaks the moment access is closed); (2) sign-in/up/out pages and actions; (3) page gating + header; (4) new specs.
- **Server pages**: `const user = await requireUser(next)`; `payload.find({ collection: 'todos', user, overrideAccess: false, … })`. Never call `find` without `user` in frontend code.
- **Owner hook** must also cope with the Payload admin create form (it sends no owner → hook sets `req.user.id`).
- **Users `beforeValidate`**: guard on `operation === 'create' || 'password' in data`; do not run on `login` (login is not a create/update operation, so it is unaffected).
- **`afterError` on Users**: (a) ValidationError shape restoration (copy of Todos' hook, extract to `src/lib/errorShape.ts` shared by both); (b) if `error.name` is `LockedAuth` or `AuthenticationError` → `{ response: { errors: [{ message: SIGN_IN_FAILED }] }, status: 401 }`.
- **Server action redirects**: call `redirect()` outside `try/catch` (Next throws a control-flow error).
- **E2E fixture**: user creation uses REST (`/api/users`, `/api/users/login`) through `context.request` — fast, and the browser page shares the cookie. Two-user tests create a second `browser.newContext()`; anonymous REST uses `playwright.request.newContext({ baseURL })`. Per-project unique emails avoid collisions across `desktop`/`phone` runs on the same DB.
- **Lockout test isolation**: dedicated fresh user; never lock the fixture user.

## Complexity Tracking

| Deviation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| `owner` is `required: false` at the schema level, enforced by `validate` + hook | AC3 requires existing rows to survive with no owner; a NOT NULL column cannot be added to a populated SQLite table without a default/backfill | `required: true` forces a default owner or deletion, contradicting AC3 |
| All F1–F3 e2e specs edited (import line only) | Closing access (AC4) makes every unauthenticated test request fail | Leaving todos readable signed-out violates AC2/AC4; per-test manual sign-in in each spec duplicates code |
| `scripts/seed-ownerless.ts` test seed | Only way to have a pre-F4-style row in the fresh e2e DB to prove AC3's "not visible to anyone" through the real API | Raw SQL needs an extra client dependency; `payload.create` correctly refuses an ownerless todo |
