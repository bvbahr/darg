---
date: 2026-12-17
read_if:
  - you judge W3.2 or a lock row on the 4x4
refs:
  - src/assets/classic_theory_test.pmr
  - src/sim/theory_fixture.pmr#rear_lock_hold
---

# L-VTW2XTKXRWXHV4DU The 4x4's rear wheels differ at the full pedal: RL locks while RR rolls

## Observation
At the full pedal, theory gives both rear wheels a positive rolling margin: 0.0071 for RL and 0.0703 for RR. RL's margin of 0.7 % is inside the model's approximation, so theory cannot say whether RL starts to lock. The lock hold says what happens once a wheel is locked on its own:
- A positive hold sustains a lock. RL's hold is +21.4 N·m, so a locked RL stays locked.
- RR's hold is −25.9 N·m, so a locked RR cannot stay locked.

The run settles what theory leaves open. At both rates (T2b, w-brake-4x4), RL locks and RR keeps rolling, at a least spin ratio of about 0.80 at 60 Hz and 0.95 at 240 Hz.

## Why it matters
The centred box car has the same margin on both rear wheels, so its rows could never show the sides differ. Any W row on the 4x4 that expects both rear wheels to behave alike will see RL lock while RR rolls. This stops holding if the 4x4's mass distribution or its rear brake torque changes.
