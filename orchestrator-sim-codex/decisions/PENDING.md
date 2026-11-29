# Pending decisions

## F4 sign-in and todo ownership

- Impact **High**. Archon run `797c2f20-33cd-46c2-ba07-6e9c1fdb76c2` cancelled at `park-high` before specification approval, worktree creation, implementation or PR. [Issue #31](https://github.com/yogex/lab/issues/31)
- Question for the owner. Authorize the F4 sign-up, session and ownership design under AC1–AC6, including how ownerless sample records should be handled during migration.
- Options. Keep the feature parked pending an access design review. Authorize the issue as written and keep every ownerless record hidden. Amend the issue with a different onboarding or data-retention policy before implementation.
- Recommendation **Likely**. Authorize the issue's isolation requirements for the sample app, keep ownerless records inaccessible, and require human review of the migration, session lifecycle and cross-user REST tests before any merge.
- Human resume after F1–F3 are integrated and the access design is approved. Run `gh issue view 31 -R yogex/lab`, then `git fetch origin refs/heads/simulation/codex:refs/remotes/origin/simulation/codex` and `git worktree add -b simulation/codex-f4-31 /tmp/codex-f4-31 origin/simulation/codex`. Use that worktree to draft the implementation and open a human-reviewed PR targeting `simulation/codex`. The automated build route continues to park this tier.

### Human test checklist

- Verify sign-up, sign-in, generic wrong-password feedback, sign-out and signed-out redirects on both pages.
- Create todos with two throwaway users and confirm list and calendar isolation at desktop and phone sizes.
- Verify a supplied owner is ignored, ownerless records stay hidden, and the second user cannot list, fetch, modify or delete the first user's todos through REST.
- Inspect migration behavior for existing sample rows and verify the current PR head against its CI result.

F4 has no implementation, branch, PR, CI, screenshots, session result or REST isolation evidence in this run.
