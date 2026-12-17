---
date: 2026-12-17
read_if:
  - reading vehicle speed from wheel spin
  - choosing the step rate for rolling contact
refs:
  - physics/wheel_contact_test.pmr#attribute_settings
---

# L-DLDEIM7MAO5ODURB A driven round wheel's steady slip is the contact's lever from its sink, which a finer step reduces

## Observation
On the driven wheel rig the steady slip of a round wheel (sphere or capsule) is no force at all: the ground's push along the road and the torque the motor must have given for the wheel's spin to change as it did both read about nil, while the spin leads the road by the wheel's radius over the contact's lever, the radius less half the hub's sink into the ground, to within 0.005. The sink falls with the step rate (at 30 m/s: 58.6, 21.2 and 7.0 mm at 60, 120 and 240 Hz, four sub-steps). Raising the sub-steps alone barely moves it (60 Hz at 30 m/s: 8.54 % at 4, 6.42 % at 16), a stiffer contact with them moves it more (2.98 % at 16 sub-steps and 120 Hz), and neither the push-out speed nor twice the tyre's friction moves it; other tyre settings were not tried.

## Why it matters
Reading a car's speed from its wheels' spin overstates it by that lever. At equal solver passes a finer step wins (L-EZFAR6PEO62KH4QC); a friction change of the kind tested does not remove it, and reading the speed from the chassis does. The world's shipped 240 Hz x 8 slips 0.11, 0.44 and 1.11 % at 5, 15 and 30 m/s; the rig's 60 Hz reaches 8.5 %, so a tool or rig at a coarse step should not trust the spin. The contact's lifted sub-steps (L-5M6LS5S6PYQ2DCRV) showed no slip limited by friction beyond this lever on the sampled drive-cap and steady steps. That does not exclude the lift acting through the sink, and so the lever, since no rig holds the same wheel without lift.
