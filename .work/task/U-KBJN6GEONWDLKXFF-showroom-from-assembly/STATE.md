---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - 'The orbit view draws Assembly.parts: 72 placed parts (71 fittings and the seated spare), no fluid sites, each from its model''s primitives at its place and turn (mirrored and half-turned parts drawn with the right winding); the orbit bounds use the same transforms'
  - main builds the Assembly through a fallible production loader shared with assets/classic_fixture (no test panics or offline skips in it, vehicles.json read once), keeps the scene's vehicle selection or refuses an unsupported id, and its memory is measured and bounded with its own test; lifetimes hold across main's arenas
  - stage uploads and sizes by unique model and counts draws and kept transforms by placed primitives, keeping vehicle-local transforms reusable for game-drive's per-body poses
  - 'Tests: 72 instances, no fluid site, the seated spare where the assembly''s chassis mass puts it, a mirrored part''s transform; main_test''s orbit framebuffer test migrated; tools/smoke passes'
  - The placements-only drawing path (VehicleLook's sites) is retired, and B-BJUSX2YU7N7JEEFB is closed by this task
  - The PR into pomar is merged after an astra review, with a learning on the five dimensions
---

# task/showroom-from-assembly

## Purpose
The orbit view draws exactly the parts darg simulates (the assembly's fittings and seated spare, no fluid sites), as the C3 line does, ahead of game-drive

## Scope
In: the production loader (assets/vehicle_load) shared with the test fixture, the stage and showcase drawing Assembly.parts, retiring the placements-only look
Out: the rig and the bodies' poses (game-drive), main's loop, flags and frames

## Context & constraints
The look took 4.4 MB; the assembly's load keeps the parse trees of vehicles.json and the manifest and takes 44.7 MB, freed with the vehicle arena after the stage upload (main.play). Kept from the look: the pack reader, now vehicle_load::Fetched.open. Retired: VehicleLook, placements::parts and placements::placing.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
PR into pomar, green CI, merge.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- tools/check ok; tools/pomar test src 841 passed 0 failed; tools/smoke 6 passed incl. test_gl_the_orbit_view_draws_the_showcased_vehicle; orbit captures in /scratch/agent1/darg/U-KBJN6GEONWDLKXFF/evidence/contact.png
- showcase_test: test_the_showroom_draws_the_assemblys_parts_and_no_fluid_site (72 parts, no fluid model or part), test_every_part_is_drawn_where_the_physics_weighs_it (every part's transform lands its model's centre of mass where mass::Piece.place does; mirrored determinants negative; spare at -0.44875,1.25,-1.73625), test_a_parts_transform_turns_then_places_the_model
- classic_load_test: loads in LOAD_BYTES (measured peak 44,724,296 bytes of 64 MiB; old look 4.4 MB), test_the_loaded_vehicle_outlives_the_pack (pack arena freed and overwritten), unsupported id refused by name
- criterion 6: astra reviewed 0a060a0, ready after three fixes (release.json only in the test fixture; emitted pieces walked beside the parts, failing under a spare-transform swap; the pack-layout decision's prose), all fixed in 51698a3; the PR merge and CI follow

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision (D-OJ6RMIL4FR37LSSA): the showroom draws Assembly.parts through assembly::transform, the one place a part's turn becomes a matrix; mass::Piece.place and the drawing agree on it by test (refs: src/content/assembly.pmr#transform)
- [x] learning (L-MFVAZFRCLAP2DEX7): five dimensions - toolchain: a test file whose module imports the fixture cannot sit beside the module the fixture imports (import cycle), so loader tests live in classic_load_test; development friction: a function returning a type of its module must be Type.fn, a function of a value fn name(x); FFI: none touched; correctness: json strings are views of the parsed text, so an assembly built from pack text dangled once the pack arena was freed - Assembly.build now copies each sidecar's text, proved by overwriting the freed pack; performance: the vehicles.json and manifest parse trees, not the models, take 44.7 MB of the load (old look 4.4 MB), freed with the vehicle arena after the stage upload; separating pomar from Box3D: nothing here touches the binding
- [x] backlog (B-ZWRERMNC2PRHCPFD): parse vehicles.json and the manifest in a scratch arena so the vehicle arena holds only the assembly (44.7 MB peak now), when game-drive keeps the assembly for the run
- [x] backlog (B-35XHUQF5BZS4SHNT, for game-drive): game-drive must move vehicle_arena.free_all() in main.play past rig derivation; the assembly is valid until it

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 executed: showroom draws Assembly.parts through assets/vehicle_load; VehicleLook, placements::parts and placements::placing retired; pack reader kept as vehicle_load::Fetched.open
- 2026-12-16 astra review fixes: release.json required only by the test fixture; emitted pieces walked beside parts (fails under a spare-transform swap: shown[next].local of wheel_205r16 was identity); D-TYZO prose describes the one assembly path
- 2026-12-16 phase execute → finalize
