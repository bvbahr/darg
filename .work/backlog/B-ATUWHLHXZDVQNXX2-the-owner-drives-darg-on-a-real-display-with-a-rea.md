---
created: 2026-12-16
needs: owner
---

# B-ATUWHLHXZDVQNXX2 The owner drives darg on a real display with a real keyboard and gamepad

## Why
S1's window criterion was shown headless: Xvfb with Mesa, scripted commands, virtual SDL gamepads. Nothing headless presses a real key or plugs in a real pad, so the input path from hardware to command is unproven until someone drives it.

## Done-when
- The owner has run dist/darg from a release build on a real display and steered the stand-in with the keyboard and with a gamepad, plugged in before and after start

## Notes
- From slice U-AX4RWFYEIX2RPTSY (S1). Build with `mise run build -- --release`; content/controls.json names the keys and axes.
- Input (U-BEUYFN5P5LVGUY4I) added for the owner's drive: the keyboard steering's feel (0.35 s rise, 0.2 s fall, half lock at 20 m/s, content/tuning.json input) and the pad's layout (south handbrake, north reset, start restart, right stick turn and recentre, d-pad zoom).
