---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - the rig is derived from the loaded assembly before the vehicle arena is freed, or the free moves past it
  - the pack arena stays freed right after the load, which the assembly survives by test
  - The car in the course's world; the stand-in retired; chassis parts and wheels drawn at interpolated poses, steered and spinning; the orbit view about the driven car
  - Opens in Chase; views and driving as DESIGN §2; reset as DESIGN §1
  - 'game_test: the real course and car under scripted commands, wheel transforms interpolated; the framebuffer check replacing the showcase''s; -start, -handbrake'
  - astra's review passes and the five-dimension learning is recorded
---

# task/game-drive

## Purpose
The program drives the 4x4 on the course (S4 wave 2): the car in the course's world, chassis and wheels drawn at interpolated poses, opening in Chase, driven and reset as the slice's DESIGN §1 and §2 say

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-35XHUQF5BZS4SHNT Derive the rig from the loaded assembly before main frees the vehicle arena

### Why
main.play frees the vehicle arena after the stage uploads; the assembly lives in it, so a rig derived later would read freed memory.

### Done-when
- the rig is derived from the loaded assembly before the vehicle arena is freed, or the free moves past it
- the pack arena stays freed right after the load, which the assembly survives by test

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- the rig keeps nothing of the vehicle arena (clones the chassis boxes, engine curve, gearbox ratios, fittings); classic_rig_test test_the_rig_outlives_the_arena_the_vehicle_was_loaded_into frees and overwrites the arena, fails with the curve left a view
- the program drives the 4x4: sim/driven_car holds the car launched at a start of the course, stepped by a command, recovered or launched again, its bodies' poses of the last two steps blended by alpha; stage draws chassis parts at the chassis pose and each wheel's parts at its wheel body's pose (origin at the hub); the stand-in, sim/world, stage/shapes and the tuning and scene stand_in/showcase are gone; scene.json names the vehicle and the first start (drive); -view defaults to chase, -start and -handbrake are flags
- mise run test: 905 passed, 0 failed; mise run smoke ok (incl. -start s5a_cruise_60 -handbrake 1); test_gl_the_chase_view_draws_the_driven_car: the car differs from the empty frame in 5.4% of the pixels, bounded 2% to 15%
- game_test (src/assets): the 4x4 on the real course at the shipped rate drives forward along the start's heading with all four wheels grounded; every body at alpha 0.5 lies between its two steps (chassis and wheels moved, rotation half the arc), front wheels drawn at the joint's steering angle, rear at none, all spun; reset puts the five bodies back within 2 mm at rest and restart launches at 16.7 m/s; the handbrake slows more than coasting. rig::DERIVE_BYTES set to 32 KB from the measured 21 KB, held by test_the_rig_derives_in_the_bytes_asked_for. Full suite 910 passed, 0 failed; mise run check and mise run smoke clean.
- Review round 1: placement resolved before the first step's command (pilot_test, both placements, held and released, 4-step frame); presses never taken under a script; orbit framebuffer test moves the car; wheel parts' composition tested with signed steering; whole 44.7 MB load overwritten, chassis left borrowed fails it; real-pack fittings test in src/assets; -start and -handbrake options tested. Checks: mise run check 0, mise run test 918 passed 0 failed, mise run smoke 6 passed.
- Review round 2: orbit framebuffer test asserts the moved car's centre at the viewport middle and the launch centre apart; distinct wheel poses at a nonzero wheel index; pending press carried through zero-step and one-step frames; camera placement at one step. mise run check 0, tests 919 passed 0 failed, smoke 6 passed.
- Review round 3: the orbit test asserts each opening shows the view it names and gates the projection checks on the opening. Harvested.
- CI green on 658f11f; merged as 31b1595 (#64)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning (L-Y32ERBPCC6PYUFVL; the arenas' margins L-U2E4HUR6KOO5TLSK, backlog B-B5HVADBJDAYJSOUK) (toolchain/dev friction): a test file's helpers are not shared with any other test file, and the one time they seemed to be (deleting shapes_test silently removed helpers another used) the coupling was accidental; a helper two test files need lives in a pub fixture module (assets/game_fixture), and the frame's logic lives in src/drive/pilot so a test drives it without devices or a clock. Correctness: a first interpolation test passed with the chassis unblended because the car barely moved between steps; assert each body moved before comparing its blend. FFI/perf/Box3D separation: no change; the rig now clones what it keeps so the load arena can be freed, derive costs 21 KB.
- [x] Decision (D-GGUP6HQ24KM6GSPL): a scripted run drives in every view and takes no press from a device, while devices drive only in Chase (DESIGN 2 says why); the lead's call, tested on the effective command in src/assets/pilot_test.pmr.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 main: rig derived into its own arena beside the vehicle load, car built in play before the vehicle arena is freed
- 2026-12-16 re-pointed two decision refs (D-S4BGFJIQWUYDF4B5, D-OJ6RMIL4FR37LSSA) at the renamed stage/vehicle_look.pmr and the chase framebuffer test; their text is untouched
- 2026-12-16 game_test added; DERIVE_BYTES measured and tightened
- 2026-12-16 Round 1 review fixes done
- 2026-12-16 phase execute → finalize
- 2026-12-16 astra round 4: ready after a learning trimmed to its reasons (658f11f); merged #64
