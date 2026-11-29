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
