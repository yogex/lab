# Checkpoint

Kept current during the run, so a usage limit that stops the session mid-turn still leaves resume steps on disk. The first limit hit at 04:40 UTC and lifted at 08:10 UTC (evidence/archon/f3-usage-limit.txt).

## Done
- Stage 0 preflight: GO, MODE A (PREFLIGHT.md).
- Harness merged into `simulation/claude` (PR #4).
- F1 #5: merged (PR #9). F2 #6: merged (PR #10). F3 #7: merged (PR #11) after 1 CI-only fix round.
- Harness update 2 merged (PR #12), update 3 merged (PR #14).
- F4 #8: PR #13 open, not merged (high tier).
- Eval: run c70e1eeb, scorecard issue #15.

## In progress
- Stage 3: report drafted; verifier next.

## Next
1. F4 #8 (high tier): run bengine-build, open the PR, do NOT merge, reject the merge gate, add a test checklist.
3. Stage 2: run bengine-eval, open eval/SCORECARD.md as an issue.
4. Stage 3: SIMULATION-REPORT.md + EVIDENCE.md, verifier (`claude -p "$(cat verification/VERIFIER_PROMPT.md)"`), author's response, "Simulation report" issue.

## Resume commands
```bash
export PATH=/root/.local/bin:$PATH ARCHON_TELEMETRY_DISABLED=1   # archon wrapper (source install, v0.17.1)
cd /home/user/lab
archon workflow status --all                       # find paused / waiting runs
archon workflow resume <run-id>                     # after a quota pause
archon workflow wait <run-id> --json                # see which gate it needs
archon workflow answer <run-id> --occurrence <occ> --as simulated-human --text "..."   # message gates
archon workflow approve <run-id> "..."              # approval gates
archon workflow run bengine-build --workflow-source /home/user/lab --branch claude/f4-auth --detach --json "$(cat evidence/runs/f4.txt)"
```
Each issue's run message is its body with first line `ISSUE #<n> TIER <normal|high>`.
