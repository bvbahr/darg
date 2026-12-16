---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - src/sim/drivetrain.pmr pure; drivetrain_test against hand-worked numbers, each with a mutation
  - Wired into car.pmr for the game path; the fixture's constant drive and raw brake untouched
  - Its PR into pomar merges after rig's, an astra review and green CI, with a learning on the five dimensions
---

# task/drivetrain

## Purpose
The engine curve through an automatic gearbox at the motors (S4 PLAN, drivetrain).

## Scope
In: src/sim/drivetrain.pmr and its test; the pedals group of content/vehicle_tuning.json (the reverse speed); after rig merges, wiring the module into src/sim/car.pmr for the game path.
Out: the fixture paths (constant torque per wheel, raw brake), low range, clutch and shift time, engine braking, gears by the driver (slice DESIGN, "The drivetrain, basic").

## Context & constraints
The module takes its figures as a Drive (curve, idle, redline, ratios) and a Leg per driven wheel (final drive, share), which the wiring builds from the typed vehicle (src/content/vehicle.pmr#Vehicle); it names no figure itself. It follows D-FPHPJDPBSYO2GXX2 on main, the Goose line's drive.
The blueprint's gearbox is `shift: manual` with shiftSimSeconds 0.25 where the design takes an automatic one (driver shifting is out of S4's scope); the figures used are the blueprint's ratios.

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
PR into pomar, green CI, merge. The overlay that reads `Car.gear` is a later task.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Criteria to proof: (1) drivetrain.pmr pure with a mutation per test: drivetrain_test, 21 tests, each failed by a named mutation, astra's part 1 review ended ready after fixes that are in; (2) wired for the game path only: car::drive and rig train_of, the fixture's wheel_commands unchanged, world tests in classic_drive_test with mutations (below), astra's re-review of 74e283e: all resolved, ready; (3) the PR, CI and merge are next; the learning is L-GAAEGC7QIHFECHU2. Final run: tools/check clean, tools/pomar test src 865 passed, 0 failed.
- drivetrain_test: 19 tests against hand-worked classic_4x4 numbers (engine 700-5200 rpm, ratios 2.9/1.9/1.4/1/0.8, reverse 2.6, final drive 3.5, share 0.25), every test failed by a named mutation of drivetrain.pmr (run one by one in batches, see the task report); tools/pomar test src 717 passed, 0 failed; tools/check clean
- Part 2: src/assets/classic_drive_test.pmr drives the rig's 4x4 through car::drive in the world. Held throttle from rest: first change up at wheel spin 53.65 +-1.5 rad/s, speed above 20 m/s in 14 s, gear never goes back. Mutation (gear fixed to first) fails it: 'stayed in gear 0'. Brake with throttle held: 19.96 m/s falls over 2 s; mutation (brake not passed on) rises to 26.8 m/s and fails it.
- Review fixes: the brake alone at 5 m/s brakes (mutation: speed read as 0 fails 'the gearbox reversed'); from rest it takes reverse with negative motor targets and goes backwards (mutation: speed read as 100 fails 'not reverse'); the climb asserts consecutive gears, decision-time spins 53.65/81.89/111.12 within 0.05 (measured gains 0.0005, 0.004, 0.01) and gear 3 at 44.9 m/s after 14 s (mutation: shaft read 1% high fails it); recover and launch reset Car.gear (mutation: reset removed fails 'a recovery left the gearbox in gear 1').
- Tolerance bite: adding 0.10 rad/s to the recorded shift spin alone (no simulation change) fails 'change up 1 was decided with the wheels at 53.749535 rad/s, not 53.65'; reverted. The exact redlines are 53.6494, 81.8861, 111.1311; the run reads them under 0.001 over.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning L-GAAEGC7QIHFECHU2: five dimensions, drivetrain part 1. Toolchain: pomar test takes only the project root (a single test file fails to resolve imports), and a full run is 26 s, so mutation runs go in batches of non-overlapping mutations (a held-ends mutation hid the redline mutation: both change the same gear choice). Development friction: the blueprint's gearbox is manual with a shift time while the design takes an automatic one, so the module's figures are the blueprint's ratios and nothing of its shift timing. FFI: none, the module is pure. Correctness: the redline decides the changes up through the third gear, but the fourth and fifth cross on torque near 5094 revs in the fourth (at 530 rad/s the fourth gives 301.1 N m and the fifth 299.0, at 540 the fifth gives 297.5 and the fourth 293.5, both within the redline), so a first-eligible-gear rule is wrong there and the tests pin it; the redline's own boundary is inclusive. Performance: none measured. Pomar vs Box3D: no Box3D in it.
- [x] decision D-VGPHC2NBSVSIOTR4: the reverse speed (1 m/s, D-FPHPJDPBSYO2GXX2) is the pedals group of content/vehicle_tuning.json, darg's own tuning, not skelly's
- [x] decision D-2SWJMINVHCSHNELS: Wiring: Train (drive, legs, reverse_below) is derived once in rig::train_of from the typed vehicle and tuning, so the car holds no figure; car::drive is the game path and wheel_commands keeps the fixture's constant torque, both through one commands_of so the brake wins in one place. The car keeps its Gear for the overlay. The 4x4's gearbox is manual in the blueprint, used here as an automatic by DESIGN.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 drivetrain.pmr written pure with drivetrain_test; the pedals tuning group reads from content/vehicle_tuning.json
- 2026-12-16 review fixes: 4th/5th torque crossover and the inclusive redline pinned in drivetrain_test
- 2026-12-16 Part 2: wired the drivetrain into car.pmr (car::drive) and rig.pmr (train_of), world tests added.
- 2026-12-16 Review fixes of the wiring: reverse tests, consecutive shifts with measured tolerance, gear reset in recover and launch.
- 2026-12-16 phase execute → finalize
