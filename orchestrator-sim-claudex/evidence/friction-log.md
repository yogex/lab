# Friction log (UTC, from timestamps)

- 2026-11-30, several session-worker restarts (around 09:3x, 12:1x, 12:5x) and one full machine restart (uptime 0 at 13:33). Background builds started with the session's background tool died with them; detached (`setsid nohup`) processes died with the machine restart at about 13:07. Disk, Codex login, Archon state and worktrees survived. F4 build run `f60f65a5` showed "running" after the restart; `archon workflow resume` skipped finished nodes and restarted the implement loop at 13:33. Lost: about 26 minutes of F4 build time (13:07 to 13:33) plus the partial iteration.
- Keyword impact rule: four false Highs needing the owner (F1 "delete", F2 "accessible", F3 "delete", F3 "admin").
- Spec folders numbered per branch: F4 (`003-auth-own-todos`) collides with F3 (`003-responsive-layout-journeys`) because F4 branched before F3 merged. Harmless here (F4 is never merged); `latest_spec` would pick the wrong folder after a later merge.
- Baseline initial migration (Payload-generated, Part A) fails to roll back (`DROP TABLE media`).
