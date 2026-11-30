# todo-cal Constitution

## Core Principles

### I. Tests first
Every acceptance criterion has a test that fails before the code exists. Unit tests (Vitest) for logic and access rules; Playwright end-to-end tests at desktop and phone sizes, on Chromium and WebKit, for anything a user sees.

### II. Small, reviewable changes
One feature per branch and pull request. No change outside the feature's scope. A reviewer must be able to read the whole diff.

### III. Data changes through migrations
Payload runs on SQLite with schema push off. Every schema change ships with a migration that applies cleanly to an empty database.

### IV. Access control on the server
Once sign-in exists, every read and write of user data is checked by Payload access rules on the server. Pages and API calls never bypass them (`overrideAccess` stays false for user requests).

### V. No secrets in the repository or logs
Secrets are generated per run and never committed or printed. The secret scan must pass.

## Technology

Next.js (TypeScript) with Payload CMS v3 inside Next, SQLite via Payload's adapter, pnpm, Vitest, Playwright. Out of scope: reminders, sharing, recurring todos, deployment.

## Governance

This constitution overrides other guidance. Changes need the owner's approval.

**Version**: 1.0.0 | **Ratified**: 2026-11-29 | **Last Amended**: 2026-11-29
