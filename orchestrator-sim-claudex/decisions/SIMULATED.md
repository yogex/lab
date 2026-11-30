# Gate and run decisions

| ID | Question | Choice | Reason | Archon run | Impact | Decided by |
|---|---|---|---|---|---|---|
| D0 | Codex login: ChatGPT or API key? | ChatGPT device login | Flat cost; the owner accepts a morning re-login if the container is replaced | — | High (credentials) | Owner, 2026-11-29 |
| D1 | Branches the run may push | `simulation/claudex` and `simulation/claudex-*` | Harness PR and one branch per feature | — | Medium | Owner, 2026-11-29 |
| D2 | Second-repo install in Part A? | Deferred until after the sim | Validate the sim first, then reuse its lessons | — | Low | Owner, 2026-11-29 |
| D3 | Config file format | JSON (`claudex.json`), read with `jq` | Keeps the scripts to `jq`. (I first wrote that no YAML parser was installed; that was wrong, PyYAML is present.) | — | Low | Orchestrator |
| D4 | F0 clarify answers, gap answers, PR and merge gates | Smoke answers: "none", "defer to build", G1 `¡Hola, <name>!`, G2 exact lowercase `es`; no PR; merge rejected | Smoke test only; recorded in `evidence/f0-smoke.md` | 57608f81, 465f5606, 7ac91565, 9f5a8feb, fc5ef99d, 32996ec8, 9d94ae2c | Low | Orchestrator |
| D5 | F1 clarify q3: tie-break for newest-first order | `createdAt` descending, then `id` descending | Recommendation; keeps the "appears at top" e2e assertion stable | ea68f478 | Low | Orchestrator (pending send until q1, q2 answered) |
| D6 | F1 clarify q4: where the 200-character limit and trimming are enforced | One shared validation function used by the Payload field (server) and the client form, unit-tested, with an inline error tied to the input | AC6 needs a unit-testable pure function; the API can be called directly, so the server must enforce it | ea68f478 | Medium | Orchestrator (pending send until q1, q2 answered) |
