---
phase: finalize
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
- Finding (fetched export, pomar e4619c0, shipped rate): at rest, each wheel's tyre and rim boxes are into its axle (asserted; printed per fitting: 0.07 m at the rear, 0.13 m at the front) and each front wheel's into the brakes (asserted per wheel; printed 7 mm); each wheel's collision sphere (radius 0.375 m) is into 6 to 8 chassis fittings (printed by name), a superset of the boxes' fittings (asserted). Per pose the test records the deepest the boxes are into any one chassis box (0.07 to 0.18 m, the most at front full lock), not per fitting. Over lower stop (-0.138 m), rest (0.062 m) and upper stop (0.262 m) with steering at both ends of the 0.698 rad lock and straight, the sphere is into at least one chassis box at all 24 poses (asserted; deepest 0.32 to 0.41 m, recorded per pose) and Box3D keeps no touching contact of any wheel body, nor of the chassis with any wheel: 48 of 48 contact checks hold (test_no_wheel_of_the_4x4_touches_its_chassis_anywhere_in_its_stroke_and_lock). A drive over a 0.25 m ridge at 5 m/s with full lock commanded and held (reached 0.592 of the 0.698 rad, and travel short of the stops) takes the wheels from travel -0.004 to 0.221 m and to 0.592 rad, the ridge is met and the chassis touches no wheel in any step (test_no_wheel_of_the_4x4_touches_its_chassis_over_a_ridge_with_full_lock_commanded). The pairs are not touched because the wheel joint's collide_connected is false: nothing else filters them (default category, mask and group everywhere), and the tyre and rim boxes are never Box3D shapes in the shipped car.
- Mutation 1, as written above: wheel.pmr collide_connected true. The stroke-and-lock test fails on its contact assertions (not the build): 48 bounds failed, each pose's 'Box3D keeps no touching contact of the wheel' and 'of the chassis with a wheel' FAIL while 'the wheel's sphere is into the chassis' still passes; the ridge test fails 'the chassis touches no wheel in any step'; the premise test passes. Taken out (collide_connected false, wheel.pmr unchanged in the diff): all three overlap tests pass. The arithmetic of the overlaps has its own hand-worked tests (src/sim/chassis_overlap_fixture_test.pmr, 5 pass). mise run test before that file: 960 passed, 0 failed; mise run check clean.
- Review round 1, disproofs written before the changed assertions run. (a) Each front wheel's tyre and rim boxes are into the brakes fitting at rest: disproved by one front wheel whose hub is moved 0.02 m outboard of its site, past the brakes' 7 mm overlap, which the old any-wheel assertion would still pass on the other wheel and the per-wheel one must fail on that wheel. (b) The chassis' contact read is not hiding a wheel contact: disproved by a read that fills its capacity, which must now panic and not pass; mutation is a capacity of 1, which the ridge run's ground and ridge contacts must fill. (c) Arithmetic tolerance 1e-5: f32 spacing near 1 is 1.2e-7 and the hand-worked cases take under ten operations with one cos, so 1e-5 is about 80 spacings, and the nearest wrong answer of any case (another axis, a missed rotation) is 0.1 or more away, 10000 times the tolerance.
- Review round 1 results. (a) With front_wheel_far's hub 0.02 m outboard the at-rest test fails on 'front_wheel_far's boxes are not into the brakes' (its axle depth fell to 0.112 from 0.132, the other front wheel unchanged), where the old any-wheel assertion passed; removed, the test passes with the brakes depth 7 mm printed per front wheel. (b) The hypothesis that the ridge run's contacts hide a wheel's was wrong: with the read's capacity at 1 the ridge run still passed, so the chassis has no touching contact at all in that run; the read now asserts that it did not fill its capacity (64), and with capacity 1 and collide_connected true it panics 'the chassis has 1 touching contacts or more' and not pass; the wheel-side read in the fixture asserts the same. (c) Tolerance derived in the test. Full suite on the final tree below.
- Final tree after review round 1: mise run check clean, mise run test 965 passed, 0 failed.
- astra review: round 1 ready after fixes, round 2 ready to merge; the lead corrected its two comment findings (the tolerance's rationale, the ridge height against the stroke)
- merged as #95 with last-impulse (#97) after one integration run, green (run 49976087695, 13m27s)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning → L-ECPY5J4JC3H3C3G5: In the shipped 4x4 the tyre and rim boxes never reach Box3D: the wheel shape is a sphere of 0.375 m that is into six to eight chassis fittings at rest and into the chassis at every probed pose, so the wheel joint's collide_connected false is the only thing between the wheels and the chassis, and it holds at the stops, rest and both ends of the lock (refs: src/sim/wheel.pmr, src/assets/classic_overlap_test.pmr, D-VRTCDD5O35MVZPRB, D-LLHROFU57NHCBAB3)
- [x] learning → L-RAECPHV3BKMYXSPG: Toolchain: pomar's test runner shows a passing test's println only under -v, and mise run test -- --run takes a substring, not a pattern
- [x] learning → L-ABCGM2IOBQZSJTUD: FFI/Box3D: b3Body_GetContactData lists touching contacts only (speculative points count), so zero from it says no manifold point formed, not that no contact object exists; the binding has no b3Body_GetContactCapacity to count the non-touching ones
- [x] backlog → B-C7Z3UEZNOZGXDOKP: bind b3Body_GetContactCapacity so a filter test can assert that no contact object exists, not only no touching one

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 executed: fixture, tests and mutation; evidence recorded
- 2026-12-17 phase execute → finalize
