---
phase: finalize
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - each call W asks for is bound, with a leaf-list entry in the layout probe where it brings a definition
  - b3MakeOffsetBoxHull, a cylinder hull, revolute/wheel joint limit and motor setters and getters, steering (joint frame/angle) calls, body linear and angular velocity get/set, and the friction mixing callback are bound in physics/box3d.pmr at the pinned revision
  - each binding that brings a struct or enum has a leaf-list entry in the layout proof, and physics/box3d.sh test passes
  - each bound call has a headless test exercising it through Box3D
---

# task/box3d-wheel-seam-calls

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-GWSAMYUH6QLSSO3Y Bind the further Box3D calls the wheel seam needs: steering, joint limits and motor getters, friction callback, cylinder hull, body velocities

### Why
TODO: the need or problem, and who has it.

### Done-when
- each call W asks for is bound, with a leaf-list entry in the layout probe where it brings a definition

### Notes
TODO


## Next
PR open; merge origin/pomar once W's first PR (#11) lands, then rerun the tests

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- physics/box3d.sh test: 20 passed (9 call tests in physics/binding_calls_test.pmr, the RevoluteJointDef leaf-list in box3d_test.pmr); tools/pomar test src 327 passed; tools/check, test-check-imports, test-hooks pass
- Bound at the pin: b3MakeOffsetBoxHull, b3CreateCylinder + b3DestroyHull, b3Body_{Get,Set}{Linear,Angular}Velocity, b3Joint_SetLocalFrame{A,B}, wheel joint suspension/spin/steering getters+setters+limits, revolute joint def/create/angle/target/limit/motor calls, b3World_SetFrictionCallback (a pomar fn passes as the C callback)
- Absent at the pin: no cylinder hull as a value (b3CreateCylinder returns a heap hull, freed with b3DestroyHull); no wheel joint getter for suspension travel (W computes it from the frames, as the car test does); revolute spring calls exist but are left unbound (nothing asks)
- merged origin/pomar (W's #11): layout proof now in physics/binding_test.pmr; the seam's externs join toolchain/sim-physics.txt after reading their sources (no device, clock or file in hull.c, wheel_joint.c, revolute_joint.c, body/joint setters)
- review fixes: create_cylinder is a checked wrapper over a private b3CreateCylinder (boundaries and refusals tested; sim-physics.txt unchanged, still lists the one extern and tools/check passes); torque asserted nonzero and bounded early; friction callback sees distinct frictions and high-bit 64-bit ids; a spin alone wakes a sleeping body. physics/box3d.sh test: 22 passed
- create_cylinder also refuses a non-finite height, radius or offset (NaN, infinity tested); test-hooks passes
- create_cylinder bounds height, radius and |y offset| to CYLINDER_MAX_SIZE (1000 m, justified in the doc comment), checks the hull's mass properties finite and frees it if not; extreme-size regression test
- shape calls are checked wrappers (density 0..MAX_DENSITY = 1e5 kg/m3, justified in the doc comment) over private raw externs; the cylinder post-check covers the centroid and every inertia entry; regression test at max size and max density and just over; src/sim/physics_world_test.pmr call sites lose #unsafe
- MAX_SHAPE_SIZE bounds cylinder, sphere and box hull sizes and offsets (BoxHull.of_box, BoxHull.of_offset_box are checked wrappers over private raw calls); boundary tests; physics 25 passed, src 465 passed
- create_hull_shape validates the hull as it stands (measures, centroid, inertia, box, every vertex, offsets inside byte count); tampered-hull test over 11 tamperings; physics 26 passed
- create_hull_shape checks density times volume, the squared-centroid lever and each inertia entry finite, as b3ComputeHullMass scales them; tamperings of 1e35 volume, 1e35 inertia and 1e30 centroid refused at max density (verified failing without the check)
- Re-review 5: create_hull_shape/create_sphere_shape now read the body's mass data and world inverse inertia after attaching (body_mass_is_usable: finite, and a turning inverse when the body has mass) and destroy_shape(true) the shape and return none otherwise; at the pin a static or kinematic body returns from b3UpdateBodyMassData before adding mass, so it is unaffected. b3InvertT with an overflowed determinant gives an all-zero inverse (a body that never turns) as often as NaN, so zero is refused too. Tests: 1000 m box at MAX_DENSITY and density 1 refused on a dynamic body, two 50 m boxes 1.2 km apart (each fine alone) refuse the second with the mass restored, the astra +-5 hulls refused with the ball's mass restored, static body takes the largest box; removing the check fails three of them. Default shape density is 1000. Added externs b3DestroyShape, b3Body_GetWorldInverseRotationalInertia to sim-physics.txt after a purity read (no I/O).
- Merged origin/pomar (#19): one destroy_hull, create_mesh_shape now a checked wrapper (density and scale bounds, body mass check; a mesh adds no mass on any body type at the pin, so it is mass-neutral), course_build/probes/mesh_slabs call the checked shape calls and refuse a box or hull the binding will not take. The post-attach check requires a finite determinant of the inertia, not a positive inverse: a body with angular motion locks has a zero world inverse inertia (the slider probes caught this).
- Re-review 6: the shape calls now decide before attaching (body_takes_mass: b3ComputeHullMass/b3ComputeSphereMass/b3Steiner, the sum, reciprocal mass, centre and inertia determinant in f32) and never touch the body on refusal; destroy-on-refusal and b3DestroyShape dropped. MIN_DENSITY 1e-3 (0 stays allowed). Tests compare world centre, linear velocity and mass data of a spinning body before and after a refusal (1e-37 density, 1e-13 m speck, offset-box second shape, heavy hulls, largest box); the post-attach read is an assert. Added externs b3ComputeHullMass, b3ComputeSphereMass, b3Steiner, b3Body_GetType, b3Body_GetWorldCenter after a purity read (pure math, no I/O).
- Re-review 7: body_takes_mass replays b3UpdateBodyMassData (body.c:939-995) in f32 and requires each intermediate finite: weighted centre, reciprocal mass, b3Steiner shifts, inertia sums, b3Det, b3InvertT step by step (the three crosses, det test, reciprocal, scale), the world inverse inertia via the body's rotation matrix, the world centre and v += cross(w, dc). Regression: inertia diag (1e20,1e20,1e-10) refused with the snapshot unchanged, (1e15,1e15,1e-10) taken.
- Re-review 8: the overflowing-cross regression test sets density 1.0 explicitly (the default 1000 overflowed the determinant already); with the replay's inverted() step replaced by a determinant-only check the test fails, with it it passes.
- PR #18 merged as 61e496a after eight astra rounds (final: replay resolves the finding; test fix verified failing on the determinant-only check). CI green: https://github.com/bvbahr/darg/actions/runs/49754815110/job/153274884168. physics/box3d.sh test 41 passed, tools/pomar test src 518 passed.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: a Box3D joint setter (steering target, limits, frames) does not wake a settled, sleeping body: a solver effect needs joint_wake_bodies first; calls to set velocities wake, so those are #alloc → L-HPUD5ELI44L7FVME
- [x] learning: pomar v0.1.0 passes a plain fn as a C callback with no adapter: it widens to ?*#unsafe fn, and a global written from it is #unsafe let mut; a test module that imports box3d needs its own file (binding_*_test.pmr), a box3d_*_test sibling cannot see the binding → L-7PLFZZXXJPJN5KR3
- [x] backlog: bind the revolute spring calls and the remaining wheel getters only when a scenario asks → B-V6524H6JYFCUI3KV
- [x] decision: shapes are refused before attaching by replaying Box3D's mass arithmetic → D-PQ5SAHZVM73KPKU7
- [x] learning: invariant bounds on native arithmetic did not converge over eight review rounds; a replay did → L-BGCBYZ5BKXKDSMUQ

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 phase execute → finalize
