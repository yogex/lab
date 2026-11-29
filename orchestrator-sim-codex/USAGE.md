# G1 usage

| Session or Archon workflow | ID | UTC interval or elapsed | Input tokens | Output tokens | Cost |
|---|---|---|---|---|---|
| Orchestrating Cloud Codex | `6b0c754b-1074-83ed-ac74-a449bd3f3043` | G1 observed from 18:56:52 to 19:08:50 UTC, 11m 58s through checkpoint. Full session elapsed N/A. | N/A | N/A | N/A |
| Headless smoke attempt 1 | N/A | 18:56:52.707–18:56:52.775, observed in stderr | N/A | N/A | N/A |
| Headless smoke attempt 2 | `01a228ab-36b9-7283-83bb-411720faf244` | 18:57:18.887–18:57:20.423, observed in stderr | N/A | N/A | N/A |
| Standalone folder discovery session | `01a228b1-bf0f-71b3-a3e5-ea225fa32f74` | 19:04:26.939–19:04:28.787, observed in stderr | N/A | N/A | N/A |
| Archon Bash | `11c046b2-6b30-4d3c-b8ea-e5ff01665e11` | 19:03:06–19:03:07, 1 s | N/A | N/A | N/A |
| Archon echo gate and continuation | `297a5d16-d6f1-4691-beb4-3fc76a17a972` | 19:03:08–19:03:54, 46 s including pause | N/A | N/A | N/A |
| Archon Codex provider | `a77e8a34-a090-462f-a4e1-d89d3e843369` | 19:04:29–19:04:31, 2 s | N/A | N/A | N/A |

Date 2026-11-29. The first smoke failed before session assignment. The other headless Codex turns failed before a completed-turn usage record. Archon reported unknown totals for the shell workflows and the failed provider workflow. Archon intervals are from its SQLite run table at one-second resolution. The orchestrating Cloud session did not expose full elapsed time, token totals or cost to this run. Stderr intervals are observed log windows, not provider latency.

## Updated-brief G1 rerun

| Session or workflow | ID | Observed UTC interval or run elapsed | Tokens and cost |
|---|---|---|---|
| Orchestrating Cloud Codex | `6b0c754b-1074-83ed-ac74-a449bd3f3043` | Rerun began at 20:54:14. Full session elapsed N/A. | N/A, platform counters unavailable |
| Fresh headless smoke | `01a22916-4362-75c3-b30f-aec4d355849d` | 20:54:14.555–20:54:15.491 in stderr | N/A, turn failed |
| Standalone discovery | `01a22918-aab3-7012-bc37-72beecc1b14e` | 20:56:52.075–20:56:53.299 in stderr | N/A, turn failed |
| Verifier readiness subagent | `/root/verifier_preflight` | N/A, runtime timestamps unavailable | N/A, platform counters unavailable |
| Archon Bash | `6fe26c2b-dc1f-4789-b89d-ba49fc5aab76` | 2 s | N/A, totals unknown in Archon |
| Archon echo gate | `7a289787-78bb-4441-9ba8-0614261fb101` | 35 s with pause | N/A, totals unknown in Archon |
| Archon provider | `c8a69d70-891a-43bc-9b85-19fd55f2ec7e` | 4 s | N/A, provider authentication failed |

Archon elapsed intervals come from the read-only [run records](evidence/preflight-rerun/archon-runs.jsonl).
| F1 restricted reviewer | `01a2292e-c28a-7f10-8385-e40a6067f181` | 1.5 s including review node setup | N/A, token refresh failed before a completed turn |

## Harness, feature and eval workflows

| Workflow | Run ID | Elapsed minutes | Tokens and cost |
|---|---|---:|---|
| codex-build | `10fea9cc-31c3-4d08-8da0-f95a757666d4` | 1.633 | N/A, Archon totals unavailable |
| codex-build | `72faa438-785a-466a-9074-8ce65cf5047c` | 3.467 | N/A, Archon totals unavailable |
| codex-ship | `b157fb26-80fa-4605-8494-bd14437e7e0a` | 1.417 | N/A, Archon totals unavailable |
| codex-ci-fix | `33be6832-9264-47e7-9037-41b6cb2df4c8` | 0.6 | N/A, Archon totals unavailable |
| codex-ship | `c96ea79c-e059-4990-bd4b-d9bbbaf30429` | 1.133 | N/A, Archon totals unavailable |
| codex-ci-fix | `7b8fb542-98ec-4d6b-816a-76496ad413f7` | 0.533 | N/A, Archon totals unavailable |
| codex-ship | `d392e9cd-6719-4a4e-a819-f2b6b95fbab6` | 1.133 | N/A, Archon totals unavailable |
| codex-build | `6ec72924-8477-4bcf-9066-d7e54f29e0ff` | 0.067 | N/A, Archon totals unavailable |
| codex-build | `12c4e3b5-3a2a-45cc-b47d-586763d17323` | 0.067 | N/A, Archon totals unavailable |
| codex-build | `797c2f20-33cd-46c2-ba07-6e9c1fdb76c2` | 0.0 | N/A, Archon totals unavailable |
| codex-eval | `06ee09b2-b483-4967-a5aa-87f3326dc009` | 1.783 | N/A, Archon totals unavailable |

The rehearsal routes are stubbed and have no agent usage. The live local fixture is included above. The F1 restricted reviewer failed before a completed model turn.

The G5 interactive verification attempt ran in fresh Codex session `01a22937-825a-7811-a18b-e3af29707949`. The turn failed at authentication. Tokens and cost are N/A.

The verifier stderr window was 21:30:33.290–21:30:34.550 UTC. Full provider latency is N/A.

Orchestrating Cloud rerun elapsed through the review handoff checkpoint was 40m 0s. Full Cloud session tokens and cost are N/A.
