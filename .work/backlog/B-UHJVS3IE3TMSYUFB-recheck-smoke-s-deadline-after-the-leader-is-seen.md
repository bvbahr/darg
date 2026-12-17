---
created: 2026-12-17
---

# B-UHJVS3IE3TMSYUFB Recheck smoke's deadline after the leader is seen to exit

## Why
In smoke's pump, the deadline is checked before `leader_exited()`. A leader that exits just past the deadline, while the runner is descheduled between the two checks, counts as finished instead of timed out. The program did finish, and its own status still decides the verdict, so the lead ruled it low (Astra rated it medium in review round 4 of #103). It is cheap to close.

## Done-when
- A leader seen to exit after the deadline counts as a timeout

## Notes
From task smoke-owns-its-run (U-M5B2MXD55H5FTCDI), harvested 2026-12-17. Ref: mise-tasks/smoke#pump.
