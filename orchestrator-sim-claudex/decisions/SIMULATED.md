# Gate and run decisions

| ID | Question | Choice | Reason | Archon run | Impact | Decided by |
|---|---|---|---|---|---|---|
| D0 | Codex login: ChatGPT or API key? | ChatGPT device login | Flat cost; the owner accepts a morning re-login if the container is replaced | — | High (credentials) | Owner, 2026-11-29 |
| D1 | Branches the run may push | `simulation/claudex` and `simulation/claudex-*` | Harness PR and one branch per feature | — | Medium | Owner, 2026-11-29 |
| D2 | Second-repo install in Part A? | Deferred until after the sim | Validate the sim first, then reuse its lessons | — | Low | Owner, 2026-11-29 |
| D3 | Config file format | JSON (`claudex.json`), read with `jq` | Keeps the scripts to `jq`. (I first wrote that no YAML parser was installed; that was wrong, PyYAML is present.) | — | Low | Orchestrator |
| D4 | F0 clarify answers, gap answers, PR and merge gates | Smoke answers: "none", "defer to build", G1 `¡Hola, <name>!`, G2 exact lowercase `es`; no PR; merge rejected | Smoke test only; recorded in `evidence/f0-smoke.md` | 57608f81, 465f5606, 7ac91565, 9f5a8feb, fc5ef99d, 32996ec8, 9d94ae2c | Low | Orchestrator |
| D5 | F1 clarify q3: tie-break for newest-first order | `createdAt` descending, then `id` descending | Recommendation; keeps the "appears at top" e2e assertion stable | ea68f478 | Low | Orchestrator |
| D6 | F1 clarify q4: where the 200-character limit and trimming are enforced | One shared validation function used by the Payload field (server) and the client form, unit-tested, with an inline error tied to the input | AC6 needs a unit-testable pure function; the API can be called directly, so the server must enforce it | ea68f478 | Medium | Orchestrator |
| D7 | F1 clarify q1: access rules for `todos` before sign-in | Open read, create, update, delete, with a code comment and gap issue #42 for F4 to tighten | Owner's choice (option c) | ea68f478 | High | Owner, 2026-11-30 |
| D8 | F1 clarify q2: UI when a toggle or delete fails on the server | Wait for the server before updating the list; show an error on failure (no optimistic update) | Owner's choice (option b) | ea68f478 | High (keyword "delete"; judgement: Medium) | Owner, 2026-11-30 |
| D9 | F1 spec and plan approval | Approve | All 7 ACs cited; plan carries D5 to D8, overrideAccess false, migration, four Playwright projects, Review Focus on limits, trimming, HTML, double submit, stale rows | ea68f478 | Medium | Orchestrator |
| D10 | F1 merge into simulation/claudex | Merged PR #43 (merge commit `436697a`) | Normal tier, CI green (run 46384650061), fresh review approved, owner-approved brief allows it | cec0efcb | Medium | Orchestrator |
| D11 | F2 clarify Q1: can a due date be edited or cleared later? | Creation only, no edit UI | Recommendation; the brief covers choosing a date when adding | eb0ad91c | Medium | Orchestrator |
| D12 | F2 clarify Q2: how "today" is found when the calendar renders on the server | Server renders the grid; the browser marks today and picks the default month after hydration | Recommendation; avoids the wrong day near midnight and for users far from the server | eb0ad91c | Medium | Orchestrator |
| D13 | F2 clarify Q3: navigation to /calendar | Links between list and calendar, plus a "Today" control | Recommendation | eb0ad91c | Low | Orchestrator |
| D14 | F2 clarify Q4: many or long titles in a day cell | Show all titles, wrapped; the cell grows | Owner's choice. Rated High only by the keyword rule ("accessible" contains "access") | eb0ad91c | High (keyword; judgement: Low) | Owner, 2026-11-30 |
| D15 | F2 clarify Q5: valid month range | Years 1900-2100; outside falls back to the current month | Recommendation; testable rule for invalid input | eb0ad91c | Low | Orchestrator |
| D16 | F2 spec and plan approval | Approve | Plan carries D11 to D15, migration, browser-side today, 1900-2100 month window, all four Playwright projects; Review Focus covers impossible dates, time-zone shifts, odd month values, long titles | eb0ad91c | Medium | Orchestrator |
| D17 | F2 merge into simulation/claudex | Merged PR #44 | Normal tier, CI green (run 46391151499), fresh review approved | 3f2bd1c9 | Medium | Orchestrator |
| D18 | F3 clarify q1: F3 phone cells vs D14 (all titles) | F3 overrides on phone only: count or truncated titles in cells, tap a day for its full list; desktop keeps D14 | Owner's choice; it changes the owner's earlier D14 | 86edf6b8 | Medium (escalated: overrides an owner decision) | Owner, 2026-11-30 |
| D19 | F3 clarify q2: what tapping a day does | Phone only: selects the day and shows a panel under the grid; desktop unchanged | Recommendation; least change to F2 | 86edf6b8 | Low | Orchestrator |
| D20 | F3 clarify q3: controls that must meet 44x44px on phone | Checkbox, delete, add, Prev/Next/Today, header nav links, day cells | Owner's choice. High only by keyword ("delete") | 86edf6b8 | High (keyword; judgement: Low) | Owner, 2026-11-30 |
| D21 | F3 clarify q4: where the shared header appears | Frontend pages only (/ and /calendar); Payload /admin keeps its own shell | Owner's choice. High only by keyword ("admin") | 86edf6b8 | High (keyword; judgement: Low) | Owner, 2026-11-30 |
| D22 | F3 clarify q5: showing the current page in the header | `aria-current="page"` plus a visual style; tests assert it by role | Recommendation | 86edf6b8 | Low | Orchestrator |
