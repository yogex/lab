# Checkpoint (stopped on usage limit)

The verifier (attempt 1, new `claude -p` session, started 09:54 UTC) hit the provider's 5-hour limit before writing `verification/FINDINGS.md`: "You've hit your 5-hour limit · resets 1:10pm (UTC)" (`evidence/verifier-attempt1.json`). It also had 17 tool calls refused by its permission allowlist, mostly `curl`/`python3` calls to the GitHub API.

## Done
- Stage 0: GO, MODE A (`PREFLIGHT.md`).
- Stage 1: F1–F3 merged (PRs #9, #10, #11); F4 PR #13 open, not merged (high tier), green CI.
- Stage 2: eval run c70e1eeb; scorecard issue #15.
- Stage 3 step 1: `SIMULATION-REPORT.md` + `EVIDENCE.md` drafted and committed (178c30c).
- Verifier prompt unchanged since the lock commit 8e3f16f (`evidence/verifier-prompt-check.txt`).

## Next (after 13:10 UTC)
1. Run the verifier: a new session from the repo root, with the prompt as its only input.
2. Push the verifier's "Verifier findings" commit.
3. Add "Verification" (quote the counts, link FINDINGS.md) and "Author's response" sections to the report, commit and push.
4. Open the report as the issue "Simulation report". Its first paragraph gives the verification counts and the top 3 problems.

## Resume commands
```bash
export PATH=/root/.local/bin:$PATH ARCHON_TELEMETRY_DISABLED=1
cd /home/user/lab
git diff 8e3f16fc09c95c8d5bfeec56bb2bf43d3a033575 HEAD -- verification/VERIFIER_PROMPT.md   # must be empty
claude -p "$(cat verification/VERIFIER_PROMPT.md)" --permission-mode acceptEdits \
  --allowedTools "Read" "Glob" "Grep" "Write" "Edit" "Bash(git:*)" "Bash(ls:*)" "Bash(cat:*)" "Bash(jq:*)" \
  "Bash(sqlite3:*)" "Bash(bun scripts/eval/*)" "Bash(archon workflow get:*)" "Bash(sha256sum:*)" "Bash(gitleaks:*)" \
  "Bash(scripts/checks.sh:*)" "Bash(curl:*)" "Bash(python3:*)" --output-format json > /tmp/verifier.json
git log --oneline -1    # expect "Verifier findings"
git push -u origin claude/build-eval-engine-sim-ej65nh
```
Note: this container has no authenticated GitHub access for a child session (`gh` token invalid; api.github.com reachable only unauthenticated, if at all), so the verifier may mark PR, CI and issue claims Unverified.
