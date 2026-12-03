# Evidence for issue #56 (HARDEN pipeline)

Rules (from #56): no row, no claim. A recorded result is never edited; a changed result gets a new row and the old one is marked superseded. Logs pass through `harness/scripts/secret-guard.sh filter` before commit.

## Preflight (Step 1)

Run 2026-12-03 00:16 to 00:20 UTC, container of session `session_016efoipS4sWRj5GT8zzaEGZ`, commit `8eea8723f82f5a6d23cdee8138e2d579951d746e` (master) unless stated.

| ID | Check | Command | Exit | Result (verbatim excerpt) | Status |
|---|---|---|---|---|---|
| P1 | Codex CLI version | `codex --version` | 0 | `codex-cli 0.172.0` | pass |
| P2 | Codex signed in | `codex login status` | 1 | `Not logged in` | **fail: device login started 00:16 UTC, waiting for the owner** (superseded by P2b) |
| P2b | Codex signed in and runs (supersedes P2) | `codex login --device-auth` (second code; first process killed when the session's machine changed), then `codex login status`, then `codex exec -m gpt-6.2-sol -c model_reasoning_effort=medium --sandbox workspace-write --skip-git-repo-check "Reply with exactly the word READY and nothing else."` | 0 | Codex log: `2026-12-03T00:25:44.550430Z  INFO codex_login::server: oauth token exchange succeeded`; status: `Logged in using ChatGPT`; exec: `model: gpt-6.2-sol` / `reasoning effort: medium` / `READY` | pass |
| P3 | Archon version | `archon --version` | 0 | `Archon CLI v0.17.1` / `Platform: linux-x64` | pass |
| P4 | Network: OpenAI hosts | `curl -s -o /dev/null -w "%{http_code}" --max-time 10 <host>` | 0 | `https://api.openai.com 421`, `https://auth.openai.com 302`, `https://chatgpt.com 200` (all reached; 421 is OpenAI's answer to a bare GET, not a proxy refusal) | pass |
| P5 | Network: other hosts this work needs | same | — | `registry.npmjs.org 200`, `pypi.org 200`, `ghcr.io 301`, `semgrep.dev 000` with proxy line `semgrep.dev:443 — connect_rejected, HTTP 403` | partial: semgrep.dev blocked (STATE-REVIEW E1) |
| P6 | `gh` push access | `git push -u origin claudex-harden-pipeline` | 0 | `* [new branch]      claudex-harden-pipeline -> claudex-harden-pipeline` (pushed `60d18c9279b653c3a378f0a2b3c64ea773ab67c5`); `gh api repos/yogex/lab --jq .permissions` → `{"admin":true,"maintain":true,"pull":true,"push":true,"triage":true}` | pass |
| P7 | `gh` REST works, GraphQL refused | `gh issue view 56 -R yogex/lab` | 1 | `HTTP 403: GitHub GraphQL is not available from Claude Code sessions; use the REST API` | pass via substitute (`gh api` REST) |
| P8 | GitHub identity | `gh api user --jq .login` | 0 | `yogex` (the owner's account, not a bot) | recorded; see STATE-REVIEW B4/A5 |
| P9 | Node and pnpm | `node -v; pnpm -v` | 0 | `v22.23.5`, `10.28.0` | pass |
| P10 | App install | `pnpm install --frozen-lockfile` (in `todo-cal/`) | 0 | `Done in 6s using pnpm v10.28.0` | pass |
| P11 | Playwright Chromium | `ls /opt/pw-browsers` | 0 | `chromium-1243`, `chromium_headless_shell-1243` | pass |
| P12 | Playwright WebKit | `pnpm exec playwright install webkit` then launch with `@playwright/test` 1.63.0 | 0 | `WebKit 26.6 (playwright webkit v2359) downloaded to /opt/pw-browsers/webkit-2359`; launch → `webkit 26.6 ok` | pass |
| P13 | Docker daemon (local ZAP) | `docker info` | 1 | `failed to connect to the docker API at unix:///var/run/docker.sock` | fail locally; ZAP runs in CI (STATE-REVIEW E2) |
| P14 | Gitleaks | `which gitleaks` | 0 | `/usr/local/bin/gitleaks` | pass |
| P15 | bubblewrap (Codex sandbox) | `which bwrap` | 0 | `/usr/bin/bwrap` | pass |
| P16 | Superpowers vendored, pinned | `cat harness/vendor/superpowers/PINNED` | 0 | `commit: 22f0b463e7a5e579904dd6211a520321035526f7` / `version: 7.0.2` | pass |
| P17 | Spec Kit present | `ls .specify` | 0 | `init-options.json integration.json integrations memory scripts templates workflows` | pass |
| P18 | Harness self-test baseline | `harness/scripts/selftest.sh` | 0 | `selftest: 43 passed, 0 failed` | pass |

## Verifications V1 to V41

None recorded yet.
