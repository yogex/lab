# AGENTS.md

You are working in `orchestrator-sim-claudex/` of the yogex/lab monorepo. Stay inside this folder.

## What is where

- `todo-cal/`: the app (unless the run says otherwise: the workflow prompt names the app folder for each feature, from `app_dir` in the config). Next.js (TypeScript), Payload CMS v3 inside Next, SQLite, pnpm.
- `specs/<NNN-feature>/`: `spec.md` (Spec Kit), `plan.md` (the task list you work through), `decisions.md` (decisions made after spec approval; it wins where it conflicts with `spec.md`), `gaps/`.
- `project/claudex.json`: every command and setting for this project. Checks run with `harness/scripts/checks.sh <out-dir>` from this folder.
- `harness/`: the reusable engine. Don't change it while building a feature.
- `.specify/memory/constitution.md`: project rules. Read it.

## Commands (from `todo-cal/`)

| Purpose | Command |
|---|---|
| Typecheck | `pnpm typecheck` |
| Lint | `pnpm lint` |
| Unit tests (Vitest) | `pnpm test:unit` |
| Create a migration | `pnpm payload migrate:create <name>` |
| Apply migrations | `pnpm migrate` |
| Build | `pnpm build` |
| End-to-end (Playwright: desktop and phone, Chromium and WebKit) | `pnpm build && pnpm test:e2e` |

Environment: `todo-cal/.env` holds a throwaway `PAYLOAD_SECRET` and `DATABASE_URL` written by the checks. Load it with `set -a; . ./.env; set +a`. Never commit it, print it, or edit it.

## Rules

- Dependencies are installed before you start. Don't run `pnpm install`, `pnpm add` or anything else that needs the network.
- Write the failing test first, then the code. Mark a plan task `- [x]` only after you ran its tests and they passed.
- Every schema change gets a migration in `todo-cal/src/migrations` (`push` is off).
- Never skip, delete, `.only`, `.skip` or weaken a test to get green. A flaky test is a bug.
- Never commit `.env`, `*.db`, `node_modules`, `.next`, test output or secrets.
- End-to-end tests use `page` locators by role or label, run at desktop and phone sizes, and must pass on WebKit too.
- If the spec, plan and `decisions.md` don't answer something, don't guess: write a gap file in `specs/<feature>/gaps/` as the build prompt describes, and stop.
