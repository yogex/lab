# Checkpoint: issue #56

- Branch: `claudex-harden-pipeline` (from master `8eea8723f82f5a6d23cdee8138e2d579951d746e`). W1 PR: branch `claudex-harden-w1` into master.
- Done: Step 0, Step 1 (P1-P18, P2b), W1 (V1, V2, V4 recorded; V3 BLOCKED on OWNER-SETUP.md)
- Scratch branches kept for the verifier: `claudex-harden-scratch-v1` (PR #57, closed), `claudex-harden-scratch-v2` (PR #58, closed)
- Open owner question: 3 (Semgrep host), needed by W3
- Next: W2 access-matrix generator in `todo-cal/tests/acceptance/access-matrix/`

Resume:
```
cd /home/user/lab && git fetch origin claudex-harden-pipeline && git checkout claudex-harden-pipeline && git merge --no-edit origin/claudex-harden-pipeline
codex login status            # must say "Logged in using ChatGPT"; else codex login --device-auth and send the code to the owner
cd orchestrator-sim-claudex && harness/scripts/selftest.sh   # expect 56 passed, 0 failed
```
