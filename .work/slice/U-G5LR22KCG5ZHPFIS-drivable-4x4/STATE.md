---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
  - BR
created: 2026-12-16
success_criteria:
  - Each figure below has one source, the box car's copies gone or derived from it
  - The 4x4's wheels are shown to touch none of its body's parts
  - The tyre shape is chosen with the export's wheel width
  - 'The S2 assembly drives as one body on wheel joints: road wheels mapped by site from typed content, spare excluded, with a basic drivetrain'
  - 'Input: gamepad with deadzones and disconnect handling, keyboard with steering assistance, default bindings'
  - Reset to a safe spawn clears velocities and interpolation history
  - A toggleable overlay shows speed, commands, wheel contact and travel, and the active tuning
  - Tuning JSON with typed partial overrides, a reload key and explicit reload errors
  - A chase camera follows the 4x4
  - A documented Linux build-and-run
  - W's scenarios W0 to W12 run on the 4x4 with their pass conditions, and the box car fixture is removed
  - The owner's feel notes come back on a dert sheet that records the build and tuning identity
---

# slice/drivable-4x4

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-XDY2FUMSUMPSJWJZ S4 makes one source of each box car figure S2 reads from skelly

### Why
W's box car (src/carspec.goose, src/tests/fixtures/boxcar.json) types in figures that S2 now reads from skelly, and some are stale: its chassis is 1678.6 kg with inertia 2994 / 3101 / 581 kg m2, from S2's superseded box method and the 1785 kg kerb weight, where the assembly's skelly-golden chassis is 1580.6 kg and 2879 / 2972 / 582. Two copies of one figure drift; S4, retiring the box car, makes one source of each.

### Done-when
- Each figure below has one source, the box car's copies gone or derived from it
- The 4x4's wheels are shown to touch none of its body's parts
- The tyre shape is chosen with the export's wheel width

### Notes
- Steering lock: carspec steering.centre_lock_radians 0.5 and vehicle_tuning steering_lock 0.5, both citing MAX_STEER_RADIANS; carspec::steering_angles (Ackermann) is what S4's steering of the typed vehicle's steered wheels needs.
- Ride: carspec ride.body_hertz 2.0 / damping_ratio 0.7 and vehicle_tuning spring_hz / damping_ratio, both citing RAYCAST_TUNING; carspec's droop and bump 0.2 against the typed vehicle's articulationMetres 0.4.
- Brakes: boxcar 900 / 850 / 1700 N m typed in, which the typed vehicle reads from skelly's brake blocks.
- Drive: boxcar's constant 490 N m per wheel against the engine curve, gearbox, range and final drive.
- Tyre: boxcar radius 0.375 m, width 0.1875 m, mass 26.6 kg, friction 0.78 as the mean of the two grips, rolling resistance 0, against the export's wheel, the assembly's wheel mass, the typed vehicle's two tyre axes and vehicle_tuning's rolling_resistance 0.015.
- Axles: boxcar half track 0.743 and axle z 1.34 / -1.2 against the assembly's wheel sites.
- Wheel contact: the wheel joint's filter covers only the body it joins (D-L4XFPUD4MV7OZTA5), and tyres overlap the axle and brake boxes by design.
- Tyre shape: the sphere (D-LSGJGT7RDXZBPSIH) has no width; revisit it against the export's wheel width.
- Friction: the world multiplies a tyre's friction by the surface's (sim::FRICTION_MIXING, MIX_MULTIPLY, D-D6H3QNYNRVQ63EBN), and S3's course gives each material its own friction; S4 sets the 4x4's tyre friction from the typed vehicle's grip against that rule, through sim::world_def, so the course's materials scale it as they scale the box car's.


## Next
A coder builds the drivable 4x4 in a worktree; astra reviews; the owner drives it and answers the feel sheet

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
