---
date: 2026-12-17
read_if:
  - reading vehicle speed from wheel spin
  - choosing the step rate for rolling contact
refs:
  - physics/wheel_contact_test.pmr#attribute_settings
---

# L-DLDEIM7MAO5ODURB A driven round wheel's steady slip is the contact's lever from its sink, which only a finer step reduces

## Observation
On the driven wheel rig the steady slip of a round wheel (sphere or capsule) is no force at all: the motor's spin torque and the ground's push along the road both read about nil, while the spin leads the road by the wheel's radius over the contact's lever, the radius less half the hub's sink into the ground, to within 0.005. The sink falls with the step rate (at 30 m/s: 58.6, 21.2 and 7.0 mm at 60, 120 and 240 Hz) and barely with the sub-steps, and not at all with the push-out speed or the tyre's grip.

## Why it matters
Reading a car's speed from its wheels' spin overstates it by that lever, and no tyre setting removes it: only a finer step does, or reading the speed from the chassis. At the shipped 240 Hz the lead is under 1 % at 30 m/s; at 60 Hz it reaches 8.5 %, so a tool or rig at a coarse step should not trust the spin.
