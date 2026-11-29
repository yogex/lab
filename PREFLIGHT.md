# Codex preflight findings

[Certain] NO-GO. GitHub authentication initially returned HTTP 401. After it recovered, the simulation base was created and GitHub test resources could be created and cleaned up. Standalone Codex authentication separately returned HTTP 401 until reauthorization. The resumed Next.js scratch app reached a different blocker.

| Check | Required | Command or probe | Result |
| --- | --- | --- | --- |
| GitHub permissions and disposable resources | Yes | GitHub API, branch push, create and delete test issue and label | Passed after credential recovery |
| Actions | Yes | Push isolated workflow and poll its run | Run started and probe branch was removed |
| Node and npm | Yes | Version checks and npm package download | Node v24.22.3, npm 11.19.1 and Payload 3.94.2 package download passed |
| Next, Payload, and SQLite | Yes | Build, start, request collection page | First build failed on module format. Second built and started, then returned HTTP 500 because the collection table was missing |
| Playwright | Yes | Install Chromium and WebKit | Download started. No headless test result before NO-GO |
| Gitleaks | Yes | Verify release checksum and run redacted scan of scratch fixture | v8.30.1 ran and found no leaks in the fixture |
| Spec Kit | Yes | Initialize Codex skills and invoke the installed specify skill | v1.4.5 loaded after reauthorization |
| Archon | Yes | Doctor, one-node bash, CLI approval gate | Passed with a repository-local Archon home and explicit Codex binary path |
| Provider | Yes | One-node Archon Codex prompt | Mode A probe passed |
| Verifier session | Yes | Fresh headless prompt | Passed after reauthorization. A no-inherited-context fallback had also passed its smoke test during the earlier auth failure |
| Locked verifier prompt | Yes | Commit and diff against lock SHA | Local Codex lock commit `4cde2e0b0d980fd4645f7354fddd0fddc7d850c5` was recorded. The commit was not published |
| Lighthouse | No | Local page audit | Did not run |
| Archon history | No | Check sqlite3, inspect database schema | sqlite3 unavailable. Node SQLite opened the database and listed the event table |

[Likely] Apply the Payload migrations before a production scratch start and repeat the collection read. The separate Claude scratch run recorded success after explicitly migrating. [Separate scratch evidence](https://github.com/yogex/lab/blob/2499bf1f95c728efcae7cc6b3a892b30ecf4c60c/evidence/preflight/04-payload-scratch.txt)

[Codex NO-GO issue](https://github.com/yogex/lab/issues/3) · [Actions probe](https://github.com/yogex/lab/actions/runs/46220253069)

## 2026-11-29 resume

**NO-GO.** Non-interactive scaffolding and migration passed. The generated app built and returned HTTP 200 for its migrated collection. Chromium passed. WebKit could not launch with the installed system libraries, and the archived verifier lock SHA could not be resolved. [Resume evidence and fixes](evidence/preflight-resume.md)
