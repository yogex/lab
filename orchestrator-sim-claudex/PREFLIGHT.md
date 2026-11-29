# Preflight (Part A1)

**GO, MODE A.** Archon runs every step: Claude nodes for spec, plan and review, Codex nodes for build work. Verifier method: new session (fresh `codex exec`). Run date 2026-11-29 (UTC), environment `lab`, integration branch `simulation/claudex` created from `master` at `18bacc1` and merged with the brief at `c86d86f`.

Most results come from the dry run earlier the same day in this session ([evidence/dry-run-2026-11-29.md](evidence/dry-run-2026-11-29.md)). The GitHub rows were run now.

| Check | Required? | Command | Result | Evidence |
|---|---|---|---|---|
| Fresh headless Codex | Yes | `codex exec --sandbox read-only 'Reply with exactly CODEX_SMOKE_OK…'` | Pass | dry run; ChatGPT login, model `gpt-6.2-sol` |
| GitHub write: push | Yes | `git push -u origin simulation/claudex` | Pass | `simulation/claudex` created on the remote |
| GitHub write: issue and label | Yes | GitHub connector: create issue with label `sim:claudex`, then close | Pass | [#36](https://github.com/yogex/lab/issues/36) created and closed; label `sim:claudex` exists |
| GitHub write: disposable branch create and delete | Yes | — | Pass via substitute | Push verified on `simulation/claudex`. Other branch names need the owner's permission. |
| Deletion of probe resources | Yes | — | Could not delete | The connector has no issue or label delete. #36 stays closed as not planned; the label is kept because the run uses it. |
| GitHub Actions | Yes | — | Pending, substitute | No claudex workflow exists yet. The harness PR's CI run is the check (Part A2). |
| Node and packages | Yes | `node --version`; npm install of the scratch app | Pass | Node v22.23.5; Payload 3.94.2 installed |
| Scratch Next.js + Payload + SQLite app | Yes | `create-payload-app … --db sqlite --no-deps`, `migrate:create`, `migrate`, `build`, `start`, `GET /api/media` | Pass | HTTP 200, `{"totalDocs":0,"docs":[]}` |
| Playwright Chromium and WebKit headless | Yes | `playwright@1.65.1 install --with-deps chromium webkit`, launch both | Pass | Both launched; needed two Playwright download hosts allowed |
| Secret scanner | Yes | Gitleaks 8.30.1 release | Pass | `gitleaks version` |
| Spec Kit | Yes | `uv tool install specify-cli --from git+…spec-kit.git@v1.4.5` | Pass | `specify` installed. Headless command run is checked in A2 with the real constitution. |
| Archon install, telemetry off, doctor | Yes | v0.17.1 release binary; `archon doctor` | Pass | All checks passed |
| Archon bash node and CLI gate | Yes | `dry-mixed` workflow; `archon workflow approve` | Pass | Gate paused and resumed the same run |
| Archon prompt step on codex provider (MODE A) | Yes | `dry-mixed` codex node; `dry-codex` with `model`, `effort` | Pass | Codex wrote its file; model and effort reached Codex |
| Per-node provider and model | Yes | `dry-mixed` | Pass | One workflow ran Opus 5.5, Sonnet 5.5, Haiku 5.5 and Codex nodes |
| Reviewer tool restriction | Yes | claude node with `allowed_tools: []` | Pass, with caveat | Could not read the file, but printed fake tool calls as text. Review node must use a fixed output schema. |
| Zero-context verifier as a new session | Yes | fresh `codex exec` | Pass | Same as the first row |
| Runs from inside `orchestrator-sim-claudex/` | Yes | `archon … --folder --cwd` | Partly checked | The dry run used `--folder --cwd` at a scratch repo root. Subfolder discovery is checked in A2. |
| Verifier prompt lock | Yes | write from INSTRUCTIONS.md, `sha256sum`, commit "Lock verifier prompt" | Pass | Commit `2d8c586a1e4cd75b6fd947f3da8fdc795f8a2c4c`, sha256 `073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa` |
| Lighthouse | No | — | Not run | Checked in the eval (Part B2) |
| Archon history with sqlite3 | No | `sqlite3` CLI; Python `sqlite3` read-only | Pass | Per-node model and cost read from `archon.db` |

## Known risks for the unattended part

- Codex's ChatGPT login lives only in this container. If the container is replaced overnight, Codex can't log in until the owner does a device login. The run then checkpoints and stops. The owner chose to keep the ChatGPT login.
- Archon records Codex tokens but not cost (a ChatGPT plan isn't billed per token).
- Codex's ChatGPT plan usage limits are unknown in size.
