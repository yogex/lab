# Checkpoint: issue #56

- Branch: `claudex-harden-pipeline` (from master `8eea8723f82f5a6d23cdee8138e2d579951d746e`). W1 PR: branch `claudex-harden-w1` into master.
- Done: Step 0, Step 1 (P1-P18, P2b), W1 (V1, V2, V4 recorded; V3 BLOCKED on OWNER-SETUP.md)
- Scratch branches kept for the verifier: `claudex-harden-scratch-v1` (PR #57, closed), `claudex-harden-scratch-v2` (PR #58, closed)
- Open owner question: 3 (Semgrep host), needed by W3
- W2: V5-V8 recorded (CI runs 47009730220, 47009749971, 47009755233, 47009758434). PR #60 head `5d587ae` (stacked on #59).
  BLOCKED: owner approval of `todo-cal/tests/acceptance/access-matrix/expected.json` (draft; see its `decisions`).
  Scratch PRs #61 (V6), #62 (V7), #63 (V8) closed; branches kept for the verifier.
- Open owner question 3 (Semgrep host) blocks W3's local Semgrep.
- Next: W3 scanners.

Resume:
```
cd /home/user/lab && git fetch origin claudex-harden-pipeline && git checkout claudex-harden-pipeline && git merge --no-edit origin/claudex-harden-pipeline
codex login status            # must say "Logged in using ChatGPT"; else codex login --device-auth and send the code to the owner
cd orchestrator-sim-claudex && harness/scripts/selftest.sh   # expect 56 passed, 0 failed
for n in 60 61 62 63; do gh api repos/yogex/lab/pulls/$n --jq '"#\(.number) \(.head.sha)"'; done   # then read their check runs
# local matrix: cd todo-cal && bash ../project/hooks/pre-checks.sh && set -a && . ./.env && set +a && pnpm migrate && pnpm build \
#   && NODE_OPTIONS="--no-deprecation --import=tsx/esm" pnpm exec playwright test --config=tests/acceptance/playwright.config.ts
```
