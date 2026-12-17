---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the attribution check's lever bound is derived the same way, or uses the trail's bound, and the 1 mm constant is gone
  - a mutation of the measured anchor fails it
---

# task/lever-allowance

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-XUPRSQJ23BCJQVIF Derive the slip attribution's 1 mm lever allowance, or replace it with the anchor trail's bound

### Why
LEVER_SOURCE (1 mm) in physics/wheel_contact_test.pmr, used by the slip attribution's check (rig-slip, U-SOLMUJWCZS46F464), was never derived. AGENTS.md asks for every bound to be derived. The traction check derives its own from Box3D's anchor recycle distance and the sink's drift over it (ANCHOR_ROUNDING, Trail, drift_of).

### Done-when
- the attribution check's lever bound is derived the same way, or uses the trail's bound, and the 1 mm constant is gone
- a mutation of the measured anchor fails it

### Notes
From anchor-traction (U-OXZ3Z4TPPZOLRQUF), astra round 3.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Held for the lead: the anchor-trail bound does not hold on the attribution's rolling windows (see Evidence); find where the lever's source differs from the anchor-age model (anchor made at a pose with another sink, the contact point not midway at creation, the anchor read against the wheel's pose after it turned) before any bound is set.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
Claim: in every attributed roll, the window's mean lever (the anchors' depth below the hub) differs from the radius less half the window's mean sink by no more than half the largest gap `gap_of` finds, per step, between the step's end sink and the sink at any trail pose within RECYCLE_DISTANCE of the step's start hub (where Box3D's recycled anchors may date from), plus ANCHOR_ROUNDING. The error of a mean is at most the largest per-step error, so the window's largest gap bounds it.

What would disprove it, written before measuring: (1) a run whose mean lever differs from the sink's by more than that bound (the anchors then date from further than the recycle distance, or the lever is not half the sink at the anchor's pose); (2) a bound so loose it passes a shifted anchor of a size the geometry rules out, shown by the mutation below; (3) the trail not reaching back RECYCLE_DISTANCE (the existing assert).

Result: disproved by (1). I recorded the sink trail through each attributed roll (step end sink against the trail poses within RECYCLE_DISTANCE of the step's start hub, largest over the window), and checked `abs(mean lever - (R - mean sink / 2)) <= 0.5 * gap + ANCHOR_ROUNDING` in `check_attribution`. Of the 38 distinct rows of the driven-slip tests (sphere and capsule, 60/120/240 Hz, 5/15/30 m/s, varied settings), several exceed it, with the gap near nil, so no sink change over the anchors' possible age explains them: 240 Hz x 4 at 5 m/s, diff +121 um, gap 0, allowed 0.12 um; 60 Hz x 4 at 30 m/s, diff -144 um, gap 0.06 um; 240 Hz x 4 at 30 m/s, diff -12.7 um, allowed 0.31 um; 240 Hz x 8 at 5 m/s, +11.4 um, allowed 1.9 um; 60 Hz x 4 at 5 m/s, -15 um, allowed 0.6 um; 120 Hz x 4 at 30 m/s, -53 um, allowed 2.4 um. All are within the old 1 mm (the largest diff is 0.14 mm). So the lever is not the radius less half the sink at a pose within the recycle distance of the step's start, to rounding; the traction check's bound does not carry over to a rolling window (its lever check reads gathering steps only). Not widened; stopped. The attempt (trail in `roll`, `gap_of`, `Measured.anchor_gap`) is saved as the diff /home/agent1/.cache/claude-tmp/claude-1001/s/615796461385/scratchpad/lever-allowance-attempt.diff and its per-row diagnostic as lever-allowance-diag.txt; the source is back at HEAD.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
