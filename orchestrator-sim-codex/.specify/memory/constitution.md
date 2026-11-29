# Todo and calendar constitution

## I. Issue acceptance criteria

Every implementation and review maps to the issue acceptance criteria. Specs, plans and tasks use the verified feature worktree and record explicit clarification decisions.

## II. Stack

Use Next.js, TypeScript, Payload v3 and SQLite. Commit a migration with every schema change. The app and test data stay within the simulation.

## III. Evidence

Run the same command locally and in CI. Keep desktop and phone coverage, with native WebKit in CI. Keep test edits visible to a separate reviewer. Preserve failing evidence and never retry past the shared two-round fix budget.

## IV. Separate review and release

The reviewer receives only the exact-head review package. The ship workflow verifies the target, approval, current head and required CI before a normal-tier merge. High-tier gates remain for the owner.

Version 1.0.0, 2026-11-29 UTC.
