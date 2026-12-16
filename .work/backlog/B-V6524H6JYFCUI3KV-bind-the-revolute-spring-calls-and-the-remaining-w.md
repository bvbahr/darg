---
created: 2026-12-16
---

# B-V6524H6JYFCUI3KV Bind the revolute spring calls and the remaining wheel getters only when a scenario asks

## Why
The wheel-seam task bound only the calls W's scenarios use. Binding more without a scenario adds externs that each need a purity read and tests no one runs. W, S2 or S4 will need them when a scenario reads a spring or a wheel getter.

## Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

## Notes
TODO
