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
- 2026-12-16 removed content/materials.json: its surfaces map repeated the course's materials and its tyre the typed vehicle's (D-7RVAN5YMEFSG4HGJ); one source for each surface figure
- 2026-12-16 tuning_source: the content folder with -tuning-override laid on the documents DESIGN s3 names (plus course/surfaces.json); Content moved to loader/content_files, loaders read through the source
