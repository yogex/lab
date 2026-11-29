# Codex wrap-up inventory

| Status | Item | Evidence or disposition |
| --- | --- | --- |
| FINALISED | Archived Codex findings | PR [#19](https://github.com/yogex/lab/pull/19) was merged at the starting checkout `51d118b`. The local preflight resume is `0197235`. |
| FINALISED | Scaffold, migration, production collection read and Chromium | [Resume checks](preflight-resume.md). |
| FINALISED | Disposable Actions run | [Run 46220253069](https://github.com/yogex/lab/actions/runs/46220253069) succeeded. Its probe branch was removed according to the archived preflight. |
| FINALISED | Original Archon smoke probes | [Redacted log](redacted-run-log.txt) records the bash, approval and Codex prompt run IDs. The original database and full run inventory are unavailable. No new Archon runs were started. |
| BLOCKED | Preflight issue [#3](https://github.com/yogex/lab/issues/3) | Recorded NO-GO. Keep the issue as evidence. |
| BLOCKED | WebKit | Initial launch failed system dependency validation. After workspace-local installation of signed Debian packages, the repeat launch still reported `liblzo2.so.2` and `libGLESv2.so.2`. Provision the native dependencies in the runtime image and rerun the original check. |
| BLOCKED | Verifier prompt lock | The recorded SHA `4cde2e0b0d980fd4645f7354fddd0fddc7d850c5` is absent from local refs and unreachable objects. The API returned HTTP 422, and fetching the exact SHA from origin returned `not our ref`. Recover the original commit and locked prompt from the earlier workspace or a Git bundle. |
| BLOCKED | Harness, feature work including F4, eval and independent verification | Preflight never passed. Codex feature or F4 PR numbers are N/A. |
| BLOCKED | GitHub publication, tag and remote cleanup | `gh auth status` reported an invalid credential. Live remote inventory is N/A. No remote changes were attempted. |
| JUNK | Preflight test issue [#1](https://github.com/yogex/lab/issues/1) | Prior issue discovery found it by title. Its current ownership and cleanup status are unverified. Invalid `gh` authentication blocks remote cleanup. |
| JUNK | Scratch scaffold, fixture, browser downloads, dependency packages and generated test output | This resume created them for local testing. |
| FINALISED | Disposable labels | Original preflight records successful test label creation and removal. Current remote inventory is N/A. |
| FINALISED | Local cleanup and scans | Removed the simulation scratch app, local database, browser downloads and temporary dependencies. Gitleaks 8.30.1 ran with redaction on the working tree and reachable local Git history. Both scans exited 0 with zero findings. Git verified ignore rules for `.env`, `*.db`, `node_modules`, `.next` and `test-results`. The index contained no `.env` files or `*.db` files. |
| FINALISED | Readout checks | Chromium verified all tabs, keyboard wraparound and the absence of horizontal overflow at a measured 375 CSS pixel viewport. |
| FINALISED | CI archive inventory | The branch contains no Codex-owned CI file. The disposable Actions probe branch was removed. The existing root `hello.yml` and `main.yml` belong to the original repository. |

## Session usage

The first resume and follow-up each used their orchestrating Codex session. Neither spawned another Codex model session or an Archon run. Exact elapsed time, model token counts and cost are N/A. The active session does not expose those counters and the earlier workspace's usage records were unavailable. Historical per-session usage is also N/A because the original run records were not exported.