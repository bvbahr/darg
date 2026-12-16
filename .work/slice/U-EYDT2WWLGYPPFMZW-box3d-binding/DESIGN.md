# Design

## Problem
pomar has no physics package. Everything physical in this milestone (W, S3, S4, S5) calls Box3D, and D-75UCGDI4NJ6HMGKU requires the binding to be proved by a small test before anything builds on it. The question is what crossing Box3D's C API from pomar takes at this revision: which calls cross as declared, which need a C adapter, and whether the result behaves as Box3D does from C.

## The pin
- Box3D `f555ee42084e0b43cbffa863f40bff8117c08896` (2026-09-16), MIT, github.com/erincatto/box3d: the revision the Goose line's physics package (`goose_physics` at `805ad8698593e2f7fb05d7b3f62d8cf75b6e435f`) vendors as `third_party/box3d`.
- Parity means the same build too: `goose_physics` builds Box3D through Box3D's own CMake, single precision (`BOX3D_DOUBLE_PRECISION OFF`), static (`BUILD_SHARED_LIBS OFF`), library only (`EXCLUDE_FROM_ALL`, no samples, tests or docs), SIMD at Box3D's default, linked with Threads. Box3D's `CMakeLists.txt` (lines 77 to 88) adds `-ffp-contract=off` for gcc and clang, because contraction into FMA is the one value-changing transform compilers enable by default. darg's build matches all of it; a difference is a parity break to record.

## What pomar's FFI allows (doc/spec/ffi.md and src/main.c at v0.1.0)
- Numbers, `bool`, pointers, `?*T` (C's nullable pointer), `*#unsafe fn` pointers, and structs by value cross, with C's layout and the platform ABI (checked by pomar's ABI suite for 138 struct shapes on x86-64 SysV).
- A struct crosses when every field crosses. Enums, `Str`, `Array`, optionals other than `?*T` and own types do not; a `[N]T` crosses inside a struct only.
- Every extern call is `#unsafe`; an extern that allocates is declared `#alloc` and called `#alloc #unsafe`, from an `#alloc` function only. Box3D allocates in `b3CreateWorld`, `b3CreateBody`, shape and joint creation and `b3World_Step`'s first growth, so those are `#alloc`.
- A pomar function goes to C as a callback: a plain `fn` widens to `*#unsafe fn` (ffi.md 1b), so a friction-mixing callback can be written in pomar.
- `#c_source(path, include =, define =, only =)` compiles C with the program, but its native command line (src/main.c 1180 to 1245) carries only `-O0 -g` or `-O2`, `-w`, includes and defines: no `-ffp-contract=off`, and no other flag. It cannot reproduce Box3D's build.
- `#library` takes a library name, and on Linux also a path: a name with a `/` or ending in `.a` or `.so` goes to the linker verbatim (src/main.c 476 to 478), relative to where `pomar` runs. The spec's wording is narrower than the code here; the code is the authority at the pin.
- Variadic C functions cannot be extern; none of the calls below is variadic.

## What Box3D's API asks at this revision (include/box3d/types.h, box3d.h, collision.h)
- Ids (`b3WorldId`, `b3BodyId`, `b3ShapeId`, `b3JointId`) are small structs of integers: they cross by value.
- `b3WorldDef`, `b3BodyDef`, `b3ShapeDef`, `b3WheelJointDef` are returned by value from `b3Default*Def()` and passed by pointer to `b3Create*`. They hold an enum (`b3BodyDef.type`), `void* userData`, callback pointers (`b3EnqueueTaskCallback*`, `b3FrictionCallback*`) and `int internalValue`. Per the spec, a pointer field crosses as `?*u8` or `?*#unsafe fn(...)`, and an enum field can be mirrored as `i32` (C's enum is an `int` on x86-64 SysV), since pomar sees C's layout, not its types.
- Workers: with `workerCount > 1` and no task callbacks, `b3CreateWorld` creates Box3D's own scheduler (src/physics_world.c 360 to 385); with 1 it runs serially. Goose sets the count only (goose_physics src/physics_core.c 545), so darg sets the count the same way and W9 compares 1 and 4 workers directly.
- Friction mixing: Box3D's default is the geometric mean (src/physics_world.c 154 to 157, 334 to 340). Goose's `MIX_MULTIPLY` is not a Box3D setting but a wrapper callback, `a * b`, installed as `b3WorldDef.frictionCallback` (physics_core.c 361 to 374, 546). The pomar line gets the same rule from a friction callback of its own, shared by W and S3. It is not one of the contact filters or pre-solve callbacks D-RVOUF5ERZNJVVNK6 keeps unused; those still need a new decision.
- Boxes: there is no box-shape call. `b3MakeBoxHull(hx, hy, hz)` returns a `b3BoxHull` by value whose `base` (`b3HullData`) indexes the arrays that follow it by offsets (types.h 2080 to 2096), so a copy stays valid; `&hull.base` goes to `b3CreateHullShape`.
- `math_functions.h` holds 84 `B3_INLINE` functions (`b3MakeRot`, vector and quaternion helpers): they are not symbols, so they are written in pomar (or taken from `std/vecmath`) rather than bound.
- Wheel joint getters exist for spin speed, motor speed, torque, steering angle and the spring settings; there is no `b3WheelJoint_GetTranslation`, so travel comes from the two bodies' transforms and the local frames (`b3Joint_GetLocalFrameA/B`), as W planned.
- Sleep is on by default (`b3DefaultWorldDef`, src/types.c 26), and the wheel joint's motor setters (src/wheel_joint.c 109 to 149) do not wake the island. `b3Body_SetAwake` and `b3Joint_WakeBodies` do.

## Approach
1. **Box3D into the build.** Box3D's own CMake builds the pinned source into a static archive with the options above (its `-ffp-contract=off` comes with it). One script owns the configure flags and the archive's location; the binding names that archive by path in `#library`, relative to the repo top, where every pomar command runs, and links Threads (`pthread`) beside it. How the source arrives (a git submodule at the pin, or a digest-checked fetch into a cache) is decided when B starts and recorded as a decision; either way its MIT licence is annotated in REUSE.toml with the text in LICENSES/ (D-JO7PNQYUUANSDMVD). Build output stays outside the repo on this host (/scratch); the archive path the binding names is a stable link or copy the script makes.
2. **Binding module.** Mirrors of the ids and of the four definitions, extern declarations for the calls below with `#link("b3...")`, and nothing else. A safe pomar layer above it is W's (the wheel seam), not this slice's.
   Calls: `b3DefaultWorldDef`, `b3CreateWorld`, `b3DestroyWorld`, `b3World_Step`, `b3DefaultBodyDef`, `b3CreateBody`, `b3Body_GetPosition`, `b3Body_GetRotation` or `b3Body_GetTransform`, `b3Body_GetLinearVelocity`, `b3Body_SetMassData`, `b3Body_SetAwake`, `b3Body_IsAwake`, `b3DefaultShapeDef`, `b3MakeBoxHull` with `b3CreateHullShape` for boxes, `b3CreateSphereShape` (or a cylinder hull) for the wheel, `b3DefaultWheelJointDef`, `b3CreateWheelJoint`, the wheel joint's spring, motor and spin getters and setters, `b3Joint_GetLocalFrameA/B`.
3. **Adapter, only if forced.** A C file of its own, each function a line or two, with a comment naming the pomar rule it works around. Expected cases from the spec: none. Each one goes into the slice's learning (D-75UCGDI4NJ6HMGKU).
4. **The proof test** (`pomar test`, headless):
   - Definitions, layout and values: a test-only C helper (`#c_source` in the test, not part of the adapter) returns `sizeof` and `offsetof` for every field of the four definitions, and reads each field's default value through C; pomar's mirror must agree on both. Then a round trip: pomar sets every field to a distinct non-default value, and the C helper reads each back by name, so two swapped fields of the same default (both zero, say) are caught.
   - World: gravity -9.81 m/s2 on y, sleep off (`enableSleep = false`), one worker, step 1/60 with 4 sub-steps (W's defaults).
   - Bodies: a static ground box; a dynamic chassis box with explicit mass data set after its shapes (S2's finding: Box3D drops a mass override when a shape is added); four wheel bodies with `allowFastRotation`, joined by wheel joints whose frames follow W's design (suspension along frame A's x, spin about frame B's z), symmetric so the car settles level.
   - Settle: after 3 s the chassis is still (speed < 0.01 m/s), and each joint's suspension travel, from the bodies' transforms and the joints' local frames, is within 20 % of the static sag the spring predicts on the joint's reduced mass (W's source 2, the check W1.1 makes). Absolute chassis height is not asserted: it also carries contact softness, which is not the ABI's.
   - Motor: spin motors on all four wheels with a target of 5 rad/s and a torque limit of 200 N m per wheel, the chassis woken explicitly (`b3Body_SetAwake`) when they are set; within 2 s the spin speed read back is within 5 % of the target on every wheel and the chassis has moved along +z. A second run with sleep on lets the car fall asleep, sets the motors without waking it, and records whether it moves: that is Box3D's behaviour, kept as a finding for W's seam, not a pass condition.
   - Teardown: the world is destroyed, and a second world built the same way gives the same final transforms bit for bit (determinism, D-F3G7J4PTL2L7V7IN).
5. **CI.** The pomar CI job from S1 runs the same script to build Box3D and then the test. Box3D's build time, cold and cached, is measured for the learning.

## Carried from the Goose line's W design (U-I4HYVZ3DFSQPMYEO, `dp dig`), to confirm here only as far as the proof needs
- The solver's axes: the wheel slides along frame A's x, spins about frame B's z, steers about A's x. Box3D's own docs and `Driving` sample agree; Goose's wrapper comment did not (a Goose fact, not carried).
- The suspension spring acts on the joint's reduced mass (about the wheel's), so the hertz set is not the body's frequency.
- Wheels need `allowFastRotation`, else spin clamps at 0.25 pi / dt.
- `b3GetWheelJointForce` (behind `b3Joint_GetConstraintForce`) is written for the old axis convention; the proof asserts nothing through it.

## Alternatives considered
- **Box3D compiled by `#c_source`:** no second build system, objects cached by pomar, but it cannot pass `-ffp-contract=off` or any flag past defines, so it breaks parity with the Goose line's build, and it compiles objects rather than the static library the criterion names. Rejected.
- **A C layer over Box3D like Goose's `goose_physics`** (502 functions): rejected; D-75UCGDI4NJ6HMGKU allows an adapter only where the ABI needs one, and a full layer would hide exactly the FFI evidence the evaluation wants.
- **Box3D double precision:** out; Goose's package is single precision, so parity rules it out (D-DD5YX23AM4W3IDTS keeps the course near the origin instead).

## Risks & open questions
- The archive path in `#library` is relative to where `pomar` runs: a pomar command from another folder fails to link. The script and the hook run from the repo top; the learning records it as friction if it bites.
- An enum mirrored as `i32` is a promise pomar cannot check; the definitions test is what holds it, and it must run on every Box3D bump.
- A pomar friction callback runs on Box3D's worker threads once workers exceed 1; whether pomar code is safe there is a question for W9, not this proof (one worker).
- If a definition does not cross at all, the evidence goes to the lead before an adapter grows past the minimum.
