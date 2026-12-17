---
created: 2026-12-17
---

# B-V3LMI4OZGROKNHU3 Measure a wheel's traction at the grip limit over a window, driving and braking

## Why
anchor-traction (L-5M6LS5S6PYQ2DCRV) shows the lift costs no push at the drive's cap, but it raises the use of mu N in the loaded sub-steps. At the limit, the push is mu times the loaded sub-steps' normal impulse. One wheelspin snapshot (3 times the drive torque) put that sum at 0.62 to 1.0 of the weight. A snapshot is not a mean, and braking was not read at all. A car that feels short of grip under hard throttle or braking may be meeting this.

## Done-when
- the push at the grip limit, as a mean over a window, against mu times the weight, driving and braking, at the shipped rate and at 60x4
- a control in which the spin does not lift: one sub-step per step at 240 Hz
- each bound derived, each with a mutation that fails it

## Notes
From anchor-traction (U-OXZ3Z4TPPZOLRQUF); its replay rig in physics/wheel_contact_test.pmr#check_traction can be reused.
