# Todo + Calendar Constitution

A throwaway stand-in product used to test a build engine. The rules below are what every spec, plan, task list, implementation and review is held to.

## Core Principles

### I. Acceptance criteria drive everything
Each feature comes from one GitHub issue with numbered acceptance criteria (AC1, AC2, ...). The spec restates every AC. Every task cites the AC it serves. Every AC has at least one automated test that names it in its title (for example `AC2: completing a todo strikes it through`). Work outside the issue's scope is not added.

### II. Tests are the gate (NON-NEGOTIABLE)
`scripts/checks.sh` must pass before review: install (frozen lockfile), typecheck, lint, unit tests (Vitest), Playwright end-to-end tests at desktop and phone sizes, and a secret scan. User-facing behaviour gets a Playwright journey, and logic that can be tested without a browser gets a unit test. No test is skipped, deleted or weakened to get to green.

### III. Payload is the backend
Data lives in Payload CMS v3 collections on SQLite (`@payloadcms/db-sqlite`) inside the Next.js app in `todo-cal/`. Every schema change ships with a migration (`pnpm payload migrate:create <name>`), because production start does not create tables. Use Payload's Local API in server code and its REST API from the browser. Do not add a second database or ORM.

### IV. Secrets stay out of git
`PAYLOAD_SECRET` is generated locally (`openssl rand -hex 32`) into `todo-cal/.env`, which is gitignored. Only `.env.example` is committed. No credentials, tokens or real user data in code, tests, fixtures or logs.

### V. Access control is explicit
Every collection declares `access` functions. Once sign-in exists (F4), a user can read and change only their own records. This is enforced on the server in Payload access control, not only hidden in the UI, and it is tested through the API.

### VI. Simple and responsive
Plain React server and client components with plain CSS. No UI framework unless a spec justifies it. Layouts work from 375px phone width to desktop without horizontal scrolling, and touch targets are at least 44px.

## Workflow

- One issue → one branch → one git worktree → one PR. PRs only, into the integration branch `simulation/claude`; never push to it directly.
- Roles run in separate fresh sessions: spec writer, builder, reviewer. The reviewer sees only the issue, spec, diff and check results.
- A failing check gets at most 2 fix rounds. A third failure marks the issue `blocked`.
- High-risk-tier PRs are never merged by the engine; a human merges them.

## Governance

This constitution overrides other guidance in specs and plans. Amendments are made by a human in a PR that changes this file.

**Version**: 1.0.0 | **Ratified**: 2026-11-29 | **Last Amended**: 2026-11-29
