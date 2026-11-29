# Agent instructions

This repository is a learning sandbox. The active project is **`todo-cal/`**, a todo + calendar web app built by an automated build engine. Ignore the other top-level folders; they are old, unrelated exercises.

## Project

- Next.js (App Router, TypeScript) with Payload CMS v3 running inside it, SQLite via `@payloadcms/db-sqlite`.
- Package manager: **pnpm** (npm 10 crashes on this dependency tree). Node 22.23.5.
- App code: `todo-cal/src/`. Payload collections: `todo-cal/src/collections/`. Config: `todo-cal/src/payload.config.ts`.
- Tests: unit tests in `todo-cal/tests/unit/*.test.ts` (Vitest); end-to-end tests in `todo-cal/tests/e2e/*.spec.ts` (Playwright, projects `desktop` and `phone`, plus `phone-webkit` in CI).
- Rules: `.specify/memory/constitution.md`. Read it before writing a spec, plan, code or review.

## Commands (run from `todo-cal/`)

| What | Command |
|---|---|
| Install | `pnpm install` |
| Typecheck | `pnpm typecheck` |
| Lint | `pnpm lint` |
| Unit tests | `pnpm test:unit` |
| E2E tests | `pnpm test:e2e` (builds the app, runs it on port 3100 with a fresh `data/e2e.db`) |
| New migration after a schema change | `pnpm payload migrate:create <name>` |
| Regenerate types | `pnpm generate:types` |
| Regenerate admin import map | `pnpm generate:importmap` |
| All gating checks | `scripts/checks.sh` (from the repo root) |

## Rules

- Never commit `.env`, databases (`*.db`) or secrets. `todo-cal/.env` is created locally by `scripts/checks.sh` with a random `PAYLOAD_SECRET`.
- Schema change → migration in the same commit, and regenerate `src/payload-types.ts`.
- Name each test after the acceptance criterion it proves, e.g. `test('AC3: ...')`.
- Never skip, delete or weaken a test to make checks pass.
- Stay inside the issue's scope. Out of scope for the whole product: reminders, sharing, recurring todos, deployment.
- Commit with clear messages. Do not push or open PRs yourself; the workflow does that.

## Spec Kit

Spec Kit commands are skills: `/speckit-specify`, `/speckit-clarify`, `/speckit-plan`, `/speckit-tasks`, `/speckit-implement`, `/speckit-converge`. Feature folders live in `specs/NNN-name/` (spec.md, plan.md, tasks.md).
