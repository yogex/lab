# Simulated human decisions

The human was asleep. Each gate, clarify question and merge decision below was made by the agent acting as a SIMULATED HUMAN, choosing the sensible default. **Every row needs your confirm or overturn.**

| # | When (UTC) | Feature | Gate / question | Choice | Reason | Archon run |
|---|---|---|---|---|---|---|
| D0 | 2026-11-29 03:30 | harness | Which branch do feature PRs merge into? | New integration branch `simulation/claude` (cut from `master` at 301078a); `master` untouched | Issue #3 shows a parallel Codex simulation in this repo using `simulation/codex`. A separate base avoids collisions and keeps your default branch clean. | n/a |
| D1 | 2026-11-29 03:30 | harness | Merge the harness PR #4 (CI, checks, constitution, Archon workflow, app skeleton) into `simulation/claude` before F1 | merge after CI green | Archon cuts feature worktrees from the base branch and reads workflow definitions from it, and CI must exist there. | n/a |
| D2 | 2026-11-29 03:36 | F1 #5 | Clarify Q1: titles over 200 chars: (A) accept and reject on submit with a message, (B) maxLength=200, (C) counter | A | Only A lets the "visible message" in the spec be shown and tested; one validation path shared by page and server. | 1e299a9e |
| D3 | 2026-11-29 03:36 | F1 #5 | Clarify Q2: update the list (A) after server confirms, control disabled while saving, or (B) optimistically with rollback | A | The list never shows unsaved state; simpler to build and test; stops double-submit duplicates. | 1e299a9e |
| D4 | 2026-11-29 03:36 | F1 #5 | Clarify Q3: newest-first tie-break: (A) createdAt desc then id desc, (B) createdAt only | A | Fixed order keeps the Playwright tests stable when SQLite timestamps tie. | 1e299a9e |
| D5 | 2026-11-29 03:40 | F1 #5 | Approve spec/plan/tasks (specs/001-todo-list @ 462277f, 26 tasks) | approve, with note: T026 manual DevTools walkthrough cannot run headless; do the curl check, skip the manual browser part | Every task cites an AC; migration task present; tests named by AC; no scope creep found in a skim. | 1e299a9e |
| D6 | 2026-11-29 04:00 | F1 #5 | Merge PR #9 (normal tier) | merged after CI run 46222576791 green and review-2 approve | Rule: normal tier merges once CI is green and review passes. Review-2 minor notes left as follow-ups (afterError workaround, tie-break test). | b63f4cf5 |
