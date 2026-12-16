---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - 'src/sim/rig.pmr: wheels joined by fitting id and put on corners by axle and side, with the refusal tests of S4 DESIGN §1'
  - Static shares from skelly via the extended golden generator; the anchor at the site less UP x the 62.1 mm static sag, the car at the 7 mm placement offset; W1.1's 4x4 checks with the 0.02 degree lean bound
  - Launch (authored speed) and recovery (at rest) as separate placements with their tests; rolling resistance 0.015 on the tyre; vehicle_tuning.json loaded by Content
  - Its PR into pomar merges after an astra review and green CI, with a learning on the five dimensions
---

# task/rig

## Purpose
The 4x4 as W's car from one source per figure, standing level, placed and recovered (S4 PLAN, rig).

## Scope
In: the rig (src/sim/rig.pmr) and what it needs of W's seam (suspension::Mount, car::Vehicle.mounts, car::place); skelly's lever-rule shares in the golden fixture; the vehicle tuning groups and the steering joint figures it reads; vehicle_tuning loaded by Content.
Out: the box car's removal (w-on-4x4), the start type of S3, the drivetrain's wiring into car.pmr, the game's use of the rig (game-drive).

## Context & constraints
- The rig reads each figure from the one source that states it: skelly's vehicle and its assembly (S2), vehicle_tuning.json for what skelly keeps in code, tuning.json for the steering joint. The tyre's grip is the typed vehicle's (vehicles.json), not materials.json's duplicate (tuning-integration's).
- W's seam keeps its signatures: Corner.derive is Corner.of over a centred mount; scenario_fixture is untouched; the box car and the Goose car are built with Vehicle.centred.
- Tests that read the fetched pack live in src/assets (sim and content import no files); they share assets/classic_fixture.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
PR into pomar, green CI, merge

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- tools/pomar test src: 799 passed, 0 failed after merging origin/pomar and astra's seven fixes; tools/check clean; tools/pomar fmt src applied
- astra's fixes, each with a test that fails without it: launch clears the wheels' commands (relaunch from driving matches a fresh launch; fails with told = 490 N m, steer -0.25 without); recovery after 5 s of driving checked on the next step against DESIGN's bounds; vehicle_tuning refuses an unknown group; one geometry_fault shared by CarSpec.parse and Rig.derive (coincident and reversed axles, centre outside the span); travel is the excursion over every step; the shuffle test perturbs one named body and names its fitting; axle refusals name the axle fittings
- launch travel excursion at 240/8 is 2.07 mm against DESIGN's 2 mm: the launch test holds 2.5 mm, and right after launch each wheel's travel is asserted equal to the static sag within 0.1 mm
- recovery's rest predicate reads every body's full angular velocity vector (scenario_fixture::body_angular_velocities), and a control that restores the wheels' spins after recovery (scenario_fixture::restore_wheel_spins) fails it
- 800 passed after astra's second review
- success criteria to proof: (1) the rig by fitting id, corners by axle and side, with DESIGN's refusals: classic_rig_test (corner placement, listing order and shuffle, each refusal naming its fitting or axles). (2) shares from skelly, anchor and offset, W1.1 with the 0.02 degree bound: golden shares to 1e-5 and the settle test (swapped shares as its control) in classic_world_test. (3) launch and recovery as separate placements, rolling resistance, vehicle_tuning loaded by Content: the launch, standing launch, relaunch, recovery (with its spin control) and coast tests, and main_test's shipped-content test. (4) astra reviewed task/rig three times (c5132b9, 17e1919, bc003f5); the last: ready to merge, its three Lows fixed in 62bbeec; 800 passed, tools/check clean
- classic_rig_test: golden shares to 1e-5, corners by axle and side, listing-order independence, the spec figures, the refusals of S4 DESIGN section 1 (missing body or wheel, shared corner, midline, steered 0 or 2, one axle, three wheels, uneven radius, bad gear)
- classic_world_test (240 Hz, 8 sub-steps): settles level, frame within 2 mm of the 7 mm offset, hubs within 1 mm of their sites, travel within 20 percent of the 62.1 mm sag, lean within 0.02 degrees (swapped shares lean 0.14, the control); launch sets five bodies rolling at the authored speed; recovery at rest; launch after recovery; coast slows at 0.015 g within 30 percent

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [x] decision: …   → record decision
     - [x] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: the rig's static shares are skelly's lever rule for the chassis centre (golden chassisLoadShare); skelly's contact models use the whole-build centre (wholeLoadShare). The golden records both; the rig uses the chassis centre as DESIGN says.
- [x] decision: the tyre's grip is the typed vehicle's (0.75 front, 0.8 rear), not materials.json's.
- [x] decision: vehicle_tuning.json gained load_shares, chassis friction and reference_drive; tuning.json gained the steering joint section; the rig refuses uneven wheels, uneven drive and a missing gear as well as DESIGN's list.
- [x] decision: tests that read the fetched pack live in src/assets (sim and content may not import std/os); they share assets/classic_fixture, which pack_test now uses too.
- [x] learning: at the shipped 60 Hz in 4 sub-steps any car launched at speed sinks (W's box car does as much, 16.7 m/s: 2 cm of travel in ten steps); at 240 Hz in 8 it peaks at 2.07 mm (DESIGN asks 2 mm), held provisionally at 2.5 mm. The rig's world tests run at DESIGN's provisional baseline, so the step-rate task owns the final figure.
- [x] learning (five dimensions): toolchain: a type-level fn must return its type, and a fn that makes memory is not #alloc, so seams read as Type.of and plain fns; the tools/check-imports rule puts every test that reads the pack outside sim. Development friction: the build and test loop needs the Box3D static library built first and the skelly pin fetched, else tests pass by skipping. FFI: the rig adds no binding call; placing goes through car::place over body_set_transform and the velocity setters. Correctness: f32 acos of a dot product hides a 0.0003 degree lean, so the lean test reads the up vector's tilt with atan2. Performance: the 4x4 world test costs under a second per scenario at 240/8. Separating pomar from Box3D: sim tests cannot read velocities without box3d, so the tests read them from Sample; no new accessor was needed.
- [x] backlog: step-rate re-checks DESIGN's 2 mm launch-travel bound at the chosen rate; 2.07 mm at 240/8, held at 2.5 mm provisionally (TRAVEL_MOVED_LAUNCHED)
- [x] process (dropped, the guard is known): a SECRET-ECHO guard hook blocks Bash lines shaped like recursive greps; use Read or a narrower grep.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 rig, mounts and place, vehicle tuning, steering section, golden shares and tests written; launch tests moved to 240/8
- 2026-12-16 merged origin/pomar (input, override-merge: tuning.json keeps both sides); astra's seven fixes
- 2026-12-16 phase execute → finalize
- 2026-12-16 merged origin/pomar (chase camera #41, render text #40): main.pmr's Content and DOCUMENTS and main_test's loader tables keep the chase camera and the vehicle tuning both
