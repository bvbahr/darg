---
created: 2026-12-16
---

# B-MWWLWXIFHAQRQ7RS Load content/vehicle_tuning.json in Content.load once S4 consumes it

## Why
The tuning document is read and tested alone; it is not part of Content.load, so the density tests that cover loaded content do not reach it.

## Done-when
- S4's vehicle reads the tuning through Content.load and the density tests cover it

## Notes
TODO
