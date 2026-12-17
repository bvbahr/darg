---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - S4 checks the real wheel, axle and brake boxes of the imported 4x4 against the collision filtering it uses, and the finding is recorded
  - A test names, from the fetched export, the chassis fittings that the built 4x4's tyre and rim boxes and its road wheel's collision shape overlap at rest, so the overlap that is filtered is real
  - A test shows that over each wheel's stroke (lower stop, rest, upper stop) and steering lock (both ends, straight) no wheel shape of the built 4x4 has a touching contact in Box3D, seen from the wheel's body and from the chassis' body, while that pose overlaps the chassis' boxes
  - The same test fails on its contact assertion when the wheel joint lets its bodies collide, and passes again with the joint as shipped
---

# task/wheel-overlap

## Purpose
Show whether the imported 4x4's wheel, axle and brake boxes collide with the chassis under the collision filtering the car uses

## Scope
In: tests on the 4x4 built through the shipped path (assets/classic_fixture, rig, car) and the fixture they use; the finding
Out: any change to the car's collision filtering, which is a design call for the lead

## Context & constraints
The car's shapes all carry Box3D's default filter; only the wheel joint's collide_connected false (sim/wheel) keeps a wheel from its chassis. The built wheel's collision shape is a sphere of the tyre's radius (D-LLHROFU57NHCBAB3), not the export's tyre and rim boxes, which stay the wheel's mass and drawing.

### Origin
Promoted from backlog: B-HOQXW6MJCAFRV4SW Verify the axle and brake boxes against the imported wheel geometry

### Why
Tyre and rim boxes overlap the axle and brake boxes in skelly-assets' export by design (D-VRTCDD5O35MVZPRB), so the wheel bodies must not collide with the chassis. W's wheel-joint fixture tests an artificial overlap, not the imported geometry, so nothing yet shows the real overlap is harmless once S4 builds the bodies.

### Done-when
- S4 checks the real wheel, axle and brake boxes of the imported 4x4 against the collision filtering it uses, and the finding is recorded

### Notes
The proof is Box3D's contacts after a step at a forced pose (src/sim/chassis_overlap_fixture.pmr, src/assets/classic_overlap_test.pmr), not the filter bits.

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Done and committed on task/wheel-overlap; awaiting the lead's review.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Claim and what disproves it, written before the mutation runs. Claim: at every pose of every wheel's stroke (lower stop, rest, upper stop) and steering lock (both ends, straight) of the 4x4 built from the fetched export, Box3D keeps no touching contact of the wheel's body and none of the chassis' body with a wheel, though the wheel's sphere is into chassis boxes there. The zero is derived from the design, not measured: the wheel joint's collide_connected false (sim/wheel) means no pair of the two bodies may be made, so any contact count above zero disproves it. The overlap premise is geometry: the sphere's radius 0.375 m against boxes of the axle and brake fittings, so a pose where no chassis box is within 0.375 m of the hub would leave the zero vacuous (the test checks each pose's sphere is into a box). Mutation 1: wheel.pmr sets collide_connected true; the sphere overlaps are 0.32 m or more deep, far past Box3D's speculative margin, so a pair that is not filtered must show as touching, and the contact assertions (not the build) must fail.
- Finding (fetched export, pomar e4619c0, shipped rate): the tyre and rim boxes overlap the chassis at rest in the axle (all four wheels, 0.07 m deep at most at the rear, 0.13 m at the front, 0.18 m at full lock) and, on the front wheels, the brakes (7 mm); each wheel's collision sphere (radius 0.375 m) is also into shell, chassis, springs, links, and on the front steering, panhard rod and radius arm, up to 0.41 m deep at rest. Over lower stop (-0.138 m), rest (0.062 m) and upper stop (0.262 m) with steering at both ends of the 0.698 rad lock and straight, the sphere is into the chassis at all 24 poses (0.32 to 0.41 m deep) and Box3D keeps no touching contact of any wheel body, nor of the chassis with any wheel: 48 of 48 contact checks hold (test_no_wheel_of_the_4x4_touches_its_chassis_anywhere_in_its_stroke_and_lock). A drive over a 0.25 m ridge at 5 m/s with full steering held takes the wheels from travel -0.004 to 0.221 m and to 0.592 rad, the ridge is met and the chassis touches no wheel in any step (test_no_wheel_of_the_4x4_touches_its_chassis_over_a_ridge_at_full_lock). The pairs are not touched because the wheel joint's collide_connected is false: nothing else filters them (default category, mask and group everywhere), and the tyre and rim boxes are never Box3D shapes in the shipped car.
- Mutation 1, as written above: wheel.pmr collide_connected true. The stroke-and-lock test fails on its contact assertions (not the build): 48 bounds failed, each pose's 'Box3D keeps no touching contact of the wheel' and 'of the chassis with a wheel' FAIL while 'the wheel's sphere is into the chassis' still passes; the ridge test fails 'the chassis touches no wheel in any step'; the premise test passes. Taken out (collide_connected false, wheel.pmr unchanged in the diff): all three overlap tests pass. The arithmetic of the overlaps has its own hand-worked tests (src/sim/chassis_overlap_fixture_test.pmr, 5 pass). mise run test before that file: 960 passed, 0 failed; mise run check clean.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: In the shipped 4x4 the tyre and rim boxes never reach Box3D: the wheel shape is a sphere of 0.375 m that is into six to eight chassis fittings at every pose, so the wheel joint's collide_connected false is the only thing between the wheels and the chassis, and it holds over the whole stroke and lock (refs: src/sim/wheel.pmr, src/assets/classic_overlap_test.pmr, D-VRTCDD5O35MVZPRB, D-LLHROFU57NHCBAB3)
- [ ] learning: Toolchain: pomar's test runner shows a passing test's println only under -v, and mise run test -- --run takes a substring, not a pattern
- [ ] learning: FFI/Box3D: b3Body_GetContactData lists touching contacts only (speculative points count), so zero from it says no manifold point formed, not that no contact object exists; the binding has no b3Body_GetContactCapacity to count the non-touching ones
- [ ] backlog: bind b3Body_GetContactCapacity so a filter test can assert that no contact object exists, not only no touching one

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 executed: fixture, tests and mutation; evidence recorded
