# F0 smoke test of the harness (Part A2)

Run 2026-11-29 23:56 to 2026-11-30 00:17 UTC in this cloud session, against `harness/fixture/` (config `harness/fixture/claudex.json` with `base_branch` set to `simulation/claudex-harness`). Real Claude and Codex nodes. Branches `simulation/claudex-f0a` and `simulation/claudex-f0b`, worktrees under `../.claudex-wt/`. Smoke PRs were not opened: the PR gate was answered "SMOKE: no PR opened" and the merge gate rejected.

## Paths

| Path | Feature | Runs | Result |
|---|---|---|---|
| Clean | F0a: French greeting | design `57608f81`, build `00422ca6`, ship `fc5ef99d` | Pass. No clarify questions; plan with 10 tasks and a Review Focus (prototype keys, casing, repeated params); Codex built it in 1 loop iteration (65 s); checks green; review approved all 3 ACs; branch pushed; forge request written (gh not logged in). |
| Forced check failure | F0a + planted typo | ship `32996ec8` | Pass. Checks failed; Haiku triaged; one Codex fix round repaired it; review approved. |
| Forced review rejection | F0a + weakened unit assertion | ship `9d94ae2c` | Pass. Review 1: changes requested, important finding names the weakened test. Codex address round restored it. Review 2 approved and ruled "accept" on the changed test file. |
| Forced gap | F0b: Spanish greeting, wording left open on purpose | design `465f5606`, builds `7ac91565`, `9f5a8feb`, `60dc1c00` | Pass after fixes. Clarify raised the wording itself (`gaps_at_clarify`); answered "defer to build". Codex stopped and wrote G1 and G2; both rated Medium (keyword rule: none) and settled into `decisions.md`; build finished with all steps resolved. `gaps_mid_build`: 2. |
| Interrupt and resume | F0b build | `92afa22a` killed mid-implement, then `archon workflow resume` | Resume worked: completed nodes were skipped, the loop restarted. It then exposed the conditional-step bug below. |

## Archon runs

| Run | Workflow | Status | Started (UTC) | Claude cost (USD, Archon) |
|---|---|---|---|---|
| `d383ba7b` | claudex-design-normal | cancelled | 2026-11-29 23:56:31 | 0.2277 |
| `57608f81` | claudex-design-normal | completed | 2026-11-29 23:57:54 | 0.2792 |
| `00422ca6` | claudex-build-normal | completed | 2026-11-29 23:59:32 | 0.0000 |
| `fc5ef99d` | claudex-ship-normal | completed | 2026-11-30 00:01:00 | 0.0773 |
| `32996ec8` | claudex-ship-normal | completed | 2026-11-30 00:02:11 | 0.0762 |
| `9d94ae2c` | claudex-ship-normal | completed | 2026-11-30 00:03:53 | 0.1430 |
| `465f5606` | claudex-design-normal | completed | 2026-11-30 00:06:12 | 0.3655 |
| `7ac91565` | claudex-build-normal | completed | 2026-11-30 00:08:03 | 0.0017 |
| `9f5a8feb` | claudex-build-normal | completed | 2026-11-30 00:09:55 | 0.0010 |
| `92afa22a` | claudex-build-normal | failed | 2026-11-30 00:10:32 | 0.0000 |
| `60dc1c00` | claudex-build-normal | completed | 2026-11-30 00:16:16 | 0.0000 |

Total Claude cost Archon recorded for F0: $1.17. Codex nodes record tokens only (ChatGPT plan).

## Harness bugs found and fixed

| # | Bug | Fix | Commit |
|---|---|---|---|
| 1 | The spec writer looked in the project app, not the fixture: nothing told it which app the feature targets | `brief.sh` adds `app_dir`; every prompt names the app folder | `d0a6488` |
| 2 | Harness `state/` files showed in the review diff | Excluded from the diff | `d1573e1` |
| 3 | Build commit message cut mid-word | Plain message | `d1573e1` |
| 4 | Two gap files in one stop: only one was detected, the other never would be | `gaps.sh unsettled`, tracked per spec | `b8f62d8` |
| 5 | A build started with an unsettled gap still ran a Codex iteration | Build loop skipped while any gap is unsettled | `1caffdb` |
| 6 | Plan steps conditional on a gap could never be ticked, so the loop used all 8 iterations | No conditional plan steps; builder marks n/a; no-progress guard | `83f6d8a` |
| 7 | Archon validator: shell-quoted substitutions inside quotes, and `effort` ignored on loop nodes | Assign-then-quote everywhere; Codex default effort set to medium in its config | `c086fec` |

## Known limits

- Archon ignores `effort` on loop nodes, so the build and fix loops run at Codex's default (medium) for both tiers. Non-loop Codex nodes (address, CI fix) use the tier's effort.
- Archon records Codex tokens but no cost (ChatGPT plan).
- Smoke log IDs like `D-s3` show as `D?` in `decisions.md`; real runs use `D<n>`.
