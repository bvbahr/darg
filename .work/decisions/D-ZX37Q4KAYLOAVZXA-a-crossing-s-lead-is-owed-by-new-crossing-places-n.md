---
status: accepted
date: 2026-12-17
read_if:
  - paving or re-representing course shapes near a crossing
  - judging whether a step beside a mesh is a new boundary
refs:
  - src/loader/world_files_test.pmr#test_a_wheel_rolls_off_each_curb_of_the_jumps_meshes_as_it_did_before
  - src/sim/crossings.pmr
---

# D-ZX37Q4KAYLOAVZXA A crossing's lead is owed by new crossing places, not by a change of collision representation

## Context
Paving a jump toe turned the boxes' and ramp hulls' 20 to 100 mm sides into mesh beside the dirt box. Those sides lie 8.0 m from the centreline, under the 9.233 m a wheel needs to settle before a crossing. Read literally, the crossing criterion would make each of them a new boundary.

## Decision
The owner ruled (2026-12-17, on the jump-toes sheet) that the criterion counts new places for a wheel to cross. A change of collision representation at a place the course already had is not one. Such a step is kept where it is, and the old build is compared with the new one rolling off it.

## Why
The steps were already there, at the same places and heights. Moving them would change the course for no new crossing. What paving can change is how a wheel rolls off a step, and comparing the two builds measures that directly.

## Consequences
Paving or re-representing a shape no longer has to move its existing steps. It owes an old-versus-new comparison at each step instead. A step at a place the course did not have before still owes the full lead and the seamless-twin check.
