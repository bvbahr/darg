---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the binding exposes the body's contact capacity, and the classic overlap test asserts no contact object between a wheel and the chassis
---

# task/contact-capacity

## Purpose
Let a collision-filter test assert that no contact object exists between two bodies, not only no touching one

## Scope
In: the binding of b3Body_GetContactCapacity with a binding test; the classic overlap test asserting no contact object of a wheel or the chassis.
Out: other filter tests, any change to the car.

## Context & constraints
Every shape has Box3D's default filter; only the wheel joint's collide_connected keeps the wheels off the chassis (L-ECPY5J4JC3H3C3G5). The overlap test's world holds only the car, so capacity zero is zero with anything.

### Origin
Promoted from backlog: B-C7Z3UEZNOZGXDOKP Bind b3Body_GetContactCapacity so a filter test can assert no contact object exists

### Why
A collision-filter test can only assert that no touching contact formed (b3Body_GetContactData, L-ABCGM2IOBQZSJTUD), not that the filter kept the pair out of the broad phase entirely.

### Done-when
- the binding exposes the body's contact capacity, and the classic overlap test asserts no contact object between a wheel and the chassis

### Notes
From task wheel-overlap (U-RKCDNFYKVR64TCAR).


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Claim: a wheel (and the chassis) of the shipped 4x4 is in no contact object, at every stroke and lock pose, in a world of only the car. It would be disproved by b3Body_GetContactCapacity reading above zero for either body at any pose; derived from Box3D (body.c, contact.c): the count rises only when b3CreateContact links a pair, and a pair is made only when proxies' fat AABBs overlap and the filter and joints do not refuse it, so in this fresh fixture, read after its one step, zero means the pair never reached the broad phase's contact creation (in general it means only that no contact object exists at the call). Mutation: collide_connected = true in src/sim/wheel.pmr failed the new assertions (48 'Box3D keeps no contact object of the wheel/chassis' FAIL lines across poses), the build intact; reverted, test_no_wheel_of_the_4x4_touches_its_chassis_anywhere_in_its_stroke_and_lock passes.
- Binding test test_a_body_paired_but_apart_has_a_contact_capacity_and_no_contact_data_and_a_far_one_neither: disproved if a box 0.03 m over the ground lists a touching contact or has capacity 0, if the ground's capacity is not 1, or if a box 1 m over it has capacity above 0. Derivation (shape.c b3UpdateShapeAABBs and b3ComputeFatShapeAABB, constants.h; checked against the source): a manifold has points only within the speculative distance, 4 linear slops = 0.02 m. Each shape's box is inflated by that 0.02 m, then by a margin: 0.02 m for static ground, and for this dynamic cube min(0.05 m, 0.125 x its 0.87 m reach) = 0.05 m. A pair is made within 0.02 + 0.02 + 0.02 + 0.05 = 0.11 m, so 0.02 < 0.03 < 0.11 < 1. Mutations, each reverted: gap 0.01 m failed 'has 1 touching contacts'; near box at gap 0.12 m (past 0.11) failed 'is in 0 contact objects' (the near-box capacity assertion); a second box paired at gap 0.03 m failed only 'the ground is not in the one contact object' (ground capacity 2); the far box put 0.03 m over the ground failed 'is in 1 contact objects'. An earlier 0.1 m gap was paired, as 0.1 < 0.11. Runs: mise run check ok, test 979 passed 0 failed, box3d-test 101 passed 0 failed, test-check-imports ok.
- astra review: r1 ready after fixes (derive the 0.11 m pairing bound, mutate the near-box and ground assertions, qualify what the capacity counts), fixed in b18beeb; r2 ready after two wording fixes in this record, made by the lead
- merged as #107 (29715e7): local gate check ok, test 1004/1 with the 10 s timeout of the interpolation test at load 42 (passed alone; gate-flakes' cause), box3d-test 112; CI run 49991685239 green in 11m52s

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning → L-4GNNDA6C5VGJ4KDN: b3Body_GetContactCapacity returns body->contactCount, every contact object of the body touching or not, with any body (Box3D calls it conservative); it counts the contact objects linked at the time of the call, not the pairing history, so zero proves none exists then; a filter test in a world of only the car that reads it after the step that would pair them can assert it. refs: physics/box3d.pmr, src/assets/classic_overlap_test.pmr
- [x] learning → L-HACWFSZQSARVAKJX: a pair gets a contact object within 0.11 m for a dynamic cube of 0.5 m half-extents over static ground (speculative 0.02 m on each box, plus margins 0.02 m static and 0.05 m dynamic), well past the 0.02 m within which a manifold has points. refs: physics/binding_calls_test.pmr

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 binding bound, overlap fixture reads contact capacity of wheel and chassis
- 2026-12-17 phase execute → finalize
