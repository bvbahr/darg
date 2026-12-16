---
phase: execute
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

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] Decisions: materials.json removed outright (DESIGN said tyre stays); reload refuses a changed vehicle or target count because the GL stage is built once; generation arenas are fixed-size because arenas cannot be destroyed. Learnings: a file named like its directory makes the directory a module; a local fn named like a method is picked by UFCS and recurses; a test file cannot import a module that imports its own module.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 removed content/materials.json: its surfaces map repeated the course's materials and its tyre the typed vehicle's (D-7RVAN5YMEFSG4HGJ); one source for each surface figure
- 2026-12-16 tuning_source: the content folder with -tuning-override laid on the documents DESIGN s3 names (plus course/surfaces.json); Content moved to loader/content_files, loaders read through the source
- 2026-12-16 Reload as a transaction (drive/session): a reset or restart builds the next generation (documents, override, bindings, course, rig, world, car) beside the live one and swaps only when whole; each refusal stage leaves the old world, car, bindings and content, and names the document and path. -tuning-override and -print-tuning wired into Options and main.
