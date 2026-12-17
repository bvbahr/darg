---
date: 2026-12-17
read_if:
  - reading a program's exit status under xvfb-run
  - changing the smoke task
refs:
  - mise-tasks/smoke#STATUS_WRAPPER
---

# L-5H3APEEZHMUS7JLS xvfb-run replaces the wrapped program's exit status with 5 when it cannot remove its temp dir

## Why it matters
Debian 13's xvfb-run removes its temp dir in an EXIT trap (/usr/bin/xvfb-run, lines 85 to 87). When that fails, the trap's status replaces the program's own. On CI's runner this happened at random: a showroom that refused correctly (3) read as 5, and a rerun passed. A smoke check that fails at random teaches people to rerun CI instead of reading it, and that hides real refusals.

The program therefore records its own status to a file from inside the wrapper. Running Xvfb directly was rejected, because smoke would then have to take over the display numbering, auth and teardown that xvfb-run already handles. Why the cleanup fails on the runner is still unknown (B-VFTMXSG2DH4LD5C2).
