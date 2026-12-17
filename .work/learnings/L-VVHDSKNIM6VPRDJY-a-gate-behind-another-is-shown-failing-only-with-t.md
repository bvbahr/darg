---
date: 2026-12-17
read_if:
  - you show a scenario's gates can fail
refs:
  - src/scenario/harness.c3#check
---

# L-VVHDSKNIM6VPRDJY A gate behind another is shown failing only with the harness's check made to print

## Observation
Showing that each gate can fail, by putting a bug back and seeing the gate fail, stalls where one gate sits behind another: the first failing assert stops the test, so the later gates are never seen. Making the harness's check print its verdict without asserting, for that run only, shows every gate a bug breaks failing together; a temporary switch read by the test selects the bug, and both are reverted with an edit.

## Why it matters
Several W gates were seen to fail only this way (W5.3's slowing and speed lost behind the acceleration, W7's roll and lean behind the yaw rate, W8 and W11's runs). S4's port of the scenarios needs the same proof that each gate can fail.
