---
date: 2026-12-16
read_if:
  - starting a step-rate, fixture or gate-pinning task
refs:
  - src/sim/step_rate_fixture.pmr
  - src/loader/crossings_test.pmr
---

# L-PW4MDMU5EN6737TY Step-rate task on the five dimensions

## Observation
Toolchain: a _test module's fixtures must not import the module under test (import cycle). Dev friction: missing vehicle sources can leave the suite green, as the 4x4 tests print a skip and pass, unless DARG_REQUIRE_VEHICLE_SOURCES=1 is set; source the task env first and set it on the final run. FFI: Box3D's step rate and sub-steps trade against each other, and drift passes only at 240/8. Correctness: five hill-foot seams fall under the 3 mm yardstick at the shipped rate (listed in loader/crossings_test), and the road sink falls from 65.9 mm to 6.3 mm; why the 4x4 reaches its stroke's end at 60/4 but not at finer steps is measured, not explained. Performance: see the cost learning. Separation: rate and sub-steps live in content, the budget and tick counting in sim/stepper.

## Why it matters
Review found a gate run at production rolling resistance, a stop bound relaxed to let the chosen rate pass, a pin that accepted either side of a bound, and a mutation that supplied the very test it guarded, and approved bounds with no injected boundary case. Pin the direction, run the physics gates at zero rolling resistance, and send real and injected cases, each bound's limit and just over it, through one judge.
