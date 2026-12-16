---
created: 2026-12-16
---

# B-DTCOKS3Q6YYFOX7M Hold the automatic gearbox's gear while no driven wheel is grounded

## Why
The automatic gearbox picks its gear from the driven wheels' spin every step, so once the wheels leave the ground it hunts: on J1 it shifts from 2nd to 5th in the air and back to 2nd at the redline on landing (S4's jump-540.png, jump-630.png).

## Done-when
- The gear holds while no driven wheel is grounded

## Notes
Seen on the Goose line (car::best_gear, car::shaft_speed on main); the C3 line's port of the drive (D-FPHPJDPBSYO2GXX2) inherits the same behaviour unless it holds the gear.
