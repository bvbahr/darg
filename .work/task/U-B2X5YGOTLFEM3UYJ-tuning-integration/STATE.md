---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - -tuning-override and -print-tuning over the documents DESIGN §3 names; the surface duplication removed
  - Override tests through world construction and a measured slide on ice
  - Reload as a transaction, paired with recovery or launch as Q7 settles; tested on the moving fly-by start for each reloading command, refusals at each stage leaving the drive, its motion and identity untouched
  - astra's review passes and the five-dimension learning is recorded
---

# task/tuning-integration

## Purpose
Overrides and reload on the real documents and world

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- criterion 1/2: override through world construction: test_an_overridden_surface_is_the_friction_a_slider_slides_on (ice 0.2 and dirt 0.5, within 10% of v2/2fg and not of the file's figure); loader-level and refusal tests in loader/tuning_source_test and course_files_test; mutation (override ignored) fails the slide and the document tests; mise run test 923 passed
- assets/session_test: reset reloads then recovers at rest and restart reloads then launches at 16.7 m/s on s5a_cruise_60 (new lock 0.45, ice 0.2 read back); refusals at a loader's value, unknown key, unknown surface id, unknown binding name, unknown start, changed vehicle, unbuildable world leave pose, speed, ticks, bindings, tuning unchanged; target-count change refused; generation holds 2x the shipped world. mise run test: 929 passed, 0 failed. Mutations: refusal keeping the press fails the refusal test; success dropping the press fails both pairing tests.
- mutation: skipping the swap of the live generation on success fails the reset, restart and refusal session tests; restored.
- astra round 1, 11 findings fixed, each with a test and a mutation: refusal arena 128 documents (test_a_refusal_quoting_the_longest_key...; 64 KB arena panics); offline skip of reloaded_by (9 pass offline, DARG_REQUIRE_VEHICLE_SOURCES=1 fails); effective_text runs the loaders (test_the_printed_tuning_is_refused_where_the_loaders_refuse_it); a course without surfaces.json is refused (test_a_course_that_leaves_out_the_surfaces_document_is_refused); reload frame counted at the new rate (test_a_reload_to_another_step_rate_counts_the_frame_at_the_new_rate); refusal matrix on both presses at s5a_cruise_60 comparing all five bodies' velocities, bindings and identity; rebinding the look button lets go of a held look (test_rebinding_the_look_button_lets_go_of_a_held_look); stage keeps only light, checker and sky; comments and PILLARS. mise run test 935 passed, also with DARG_REQUIRE_VEHICLE_SOURCES=1; smoke 6 passed.
- round 2: effective_text validates and prints one snapshot (Source.snapshot; test + mutation), rate test at 11 ticks (mutation: old stepper fails), NoSurfaces asserts type, root parts path, surfaces.json; 936 tests pass
- astra review: round 1 not ready (2 High, 5 Medium, 4 Low), round 2 ready after 3 fixes, round 3 ready to merge (8111577); pomar merged in a3bd949
- CI green on 73a5f77; merged (#72)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: materials.json removed, the tyre is the vehicle's (D-6DQEVJS4447GBKCO); DESIGN s3 amended
- [x] decision: a reload refuses a changed vehicle or target count (D-KUTOSF4ZIWJJDFT3)
- [x] learning: module-folder rule (L-5RPYZRHOWBF7QIEA), UFCS picks the local fn (L-QAYFEOOTEFYG5F43), test import cycle (L-JJS2GLPFMMLFAC54), five dimensions (L-CLHOYWY6GUSPJIOQ)
- [x] backlog: redraw the stage on reload (B-TLYA66A7LQPIM2FZ)
- [x] backlog: growable world arenas (B-55B2NQVDXTQLYWYR)

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 removed content/materials.json: its surfaces map repeated the course's materials and its tyre the typed vehicle's (D-7RVAN5YMEFSG4HGJ); one source for each surface figure
- 2026-12-16 tuning_source: the content folder with -tuning-override laid on the documents DESIGN s3 names (plus course/surfaces.json); Content moved to loader/content_files, loaders read through the source
- 2026-12-16 Reload as a transaction (drive/session): a reset or restart builds the next generation (documents, override, bindings, course, rig, world, car) beside the live one and swaps only when whole; each refusal stage leaves the old world, car, bindings and content, and names the document and path. -tuning-override and -print-tuning wired into Options and main.
- 2026-12-16 phase execute → finalize
- 2026-12-16 phase finalize → execute
- 2026-12-17 phase execute → finalize
- 2026-12-17 phase finalize → execute
- 2026-12-17 phase execute → finalize
