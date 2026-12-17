---
created: 2026-12-17
---

# B-Y3QDP64SGEHGGGIQ Find why xvfb-run's cleanup fails on CI's runner

## Why
xvfb-run replaces the program's exit status when its own temp-dir cleanup fails (L-5H3APEEZHMUS7JLS), and on that path it exits before stopping Xvfb. Smoke works around both, with a status file and a group kill, but the cause on CI's runner is unknown, so a change there could bring back a wrong verdict the workaround does not cover.

## Done-when
- The cause of the cleanup failure on CI's runner is known and recorded
- Either it is fixed at its source, or the workaround is recorded as the decision, with why

## Notes
From task smoke-owns-its-run (U-M5B2MXD55H5FTCDI), harvested 2026-12-17.
