# Checkpoint: issue #56

- Branch: `claudex-harden-pipeline` (from master `8eea8723f82f5a6d23cdee8138e2d579951d746e`). W1 PR: branch `claudex-harden-w1` into master.
- Done: Step 0, Step 1 (P1-P19, P2b), W1 (V1, V2, V4 recorded; V3 BLOCKED on OWNER-SETUP.md)
- Scratch branches kept for the verifier: `claudex-harden-scratch-v1` (PR #57, closed), `claudex-harden-scratch-v2` (PR #58, closed)
- W2: V5-V8 recorded (CI runs 47009730220, 47009749971, 47009755233, 47009758434). PR #60 head `5d587ae` (stacked on #59).
  `expected.json` owner-approved 2026-12-03 (STATE-REVIEW owner answer 4). W2 done.
  Scratch PRs #61 (V6), #62 (V7), #63 (V8) closed; branches kept for the verifier.
- Owner question 3 answered "Allow semgrep": semgrep.dev on the `lab` allowlist (P19).
- W3 done: V9 (audit red, by design until Part C), V10 (semgrep red then green), V11 (ZAP report) recorded.
  PR #65 `claudex-harden-w3` → `master`, carrying W2 + W3 (#59 merged to master; #60 merged into `claudex-harden-w1` only; owner answer 6). Scratch PR #66 (V10) closed; branch `claudex-harden-scratch-v10` kept.
  `audit` job on #65 and later W PRs stays red until Part C (V9); every other job must be green.
  The engine's local gate needs `semgrep` 1.188.0 (`uv tool install semgrep==1.188.0`); added to the `lab` setup script if the owner approved it.
- W4 code done (owner choice 1: the tests-first PR goes into the feature branch). PR #70 `claudex-harden-w4` → `claudex-harden-w3` (stacked on #65).
  Merged master's #68 (spec folder recorded in state) via claudex-harden-w3; design.yaml conflict resolved (`de2f7db`).
  V12 recorded (run `e6670732`, now abandoned: it ran the pre-tests-first workflow).
  V13: fresh F9 design run on the current workflow in `/home/user/.claudex-wt/F9` (branch `claudex-harden-f9`), log in the scratchpad `v13-design-run.log`.
  It will pause at the clarify gate (High questions → owner), then the spec gate (owner). After approval: tests-first PR opens into `claudex-harden-f9`;
  then run claudex-build-high on F9 before the owner merges → refusal (V13 red); after the merge → gate passes (V13 green).
- Owner rule (answer 5): harness changes are generic; project specifics live in config.

Resume:
```
cd /home/user/lab && git fetch origin claudex-harden-pipeline && git checkout claudex-harden-pipeline && git merge --no-edit origin/claudex-harden-pipeline
codex login status            # must say "Logged in using ChatGPT"; else codex login --device-auth and send the code to the owner
command -v semgrep || uv tool install semgrep==1.188.0
cd orchestrator-sim-claudex && harness/scripts/selftest.sh   # expect 87 passed, 0 failed
for n in 59 60 65; do gh api repos/yogex/lab/pulls/$n --jq '"#\(.number) \(.head.sha)"'; done   # then read their check runs
# local matrix: cd todo-cal && bash ../project/hooks/pre-checks.sh && set -a && . ./.env && set +a && pnpm migrate && pnpm build \
#   && NODE_OPTIONS="--no-deprecation --import=tsx/esm" pnpm exec playwright test --config=tests/acceptance/playwright.config.ts
```
