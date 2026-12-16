---
created: 2026-12-16
---

# B-F2RKJIFYFZ6SWFH7 A command that resets the props, on S4's input

## Why
`sim::reset_props` restores every prop to its authored pose (D-YSJDWFH3TAOY6YOA) but nothing calls it outside the tests; a player resetting the prop yard needs a key.

## Done-when
- A reset command, on S4's input boundary, calls `sim::reset_props` and the next frame draws the props at their authored pose

## Notes
Belongs with S4's input: the command goes through `command::Command`, never a device (D-F3G7J4PTL2L7V7IN).
