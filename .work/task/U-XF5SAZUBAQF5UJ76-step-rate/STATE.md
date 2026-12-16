---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - Step-rate re-checks DESIGN's 2 mm launch-travel bound at the chosen rate and either meets it or records the figure DESIGN should state; the rig's test constant matches it.
  - 60/4, 120/4, 240/4 and 240/8 are measured against DESIGN §1's five gates (road drop, ridge lean, drift, W8's landing bound at the candidate, the 1 ms step budget with its workload, host and statistic); only a passing candidate ships, else the task stops for diagnosis or the owner
  - The ridge and drop grounds land in W's harness (src/sim/scenario_fixture.pmr) as the slice's shared-boundary rule says
  - content/tuning.json step_hz and content/world_settings.json sub_steps are set together; S3's collision, seam, friction, target and determinism checks pass at the shipped rate, with 60/4 kept as control
  - The stepper's budget is 8/60 s with floor semantics and the remainder kept, tested on an exact scripted clock with frame counts not divisible by three
  - The release step cost is recorded as a performance learning
  - The PR into pomar is merged after an astra review, with a learning on the five dimensions
---

# task/step-rate

## Purpose
Confirm the provisional 240 Hz in 8 sub-steps against DESIGN §1's gates, and ship the rate that passes

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-EZGSBUCR62E3K5CS Step-rate re-checks DESIGN's 2 mm launch-travel bound at the chosen rate

### Why
DESIGN holds a launch's first ten steps to 2 mm of travel; the 4x4 at 240 Hz in 8 sub-steps reaches 2.07 mm and the rig's test holds it at 2.5 mm provisionally (TRAVEL_MOVED_LAUNCHED).

### Done-when
Step-rate re-checks DESIGN's 2 mm launch-travel bound at the chosen rate and either meets it or records the figure DESIGN should state; the rig's test constant matches it.

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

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
