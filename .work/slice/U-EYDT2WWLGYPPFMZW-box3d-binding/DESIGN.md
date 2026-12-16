# Design

## Problem
pomar has no physics package. Everything physical in this milestone (W, S3, S4, S5) calls Box3D, and D-75UCGDI4NJ6HMGKU requires the binding to be proved by a small test before anything builds on it. The question is what crossing Box3D's C API from pomar takes at this revision: which calls cross as declared, which need a C adapter, and whether the result behaves as Box3D does from C.

## The pin
- Box3D `f555ee42084e0b43cbffa863f40bff8117c08896` (2026-09-16), MIT, github.com/erincatto/box3d: the revision the Goose line's physics package (`goose_physics` at `805ad8698593e2f7fb05d7b3f62d8cf75b6e435f`) vendors as `third_party/box3d`.
- Parity means the same build too: `goose_physics` builds Box3D single precision (`BOX3D_DOUBLE_PRECISION OFF`), static, library only (no samples, tests or docs), SIMD at Box3D's default. darg's build matches; a difference is a parity break to record.

## What pomar's FFI allows (doc/spec/ffi.md at v0.1.0)
- Numbers, `bool`, pointers, `?*T` (C's nullable pointer), `*#unsafe fn` pointers, and structs by value cross, with C's layout and the platform ABI (checked by pomar's ABI suite for 138 struct shapes on x86-64 SysV).
- A struct crosses when every field crosses. Enums, `Str`, `Array`, optionals other than `?*T` and own types do not; a `[N]T` crosses inside a struct only.
- Every extern call is `#unsafe`; an extern that allocates is declared `#alloc` and called `#alloc #unsafe`, from an `#alloc` function only. Box3D allocates in `b3CreateWorld`, `b3CreateBody`, shape and joint creation and `b3World_Step`'s first growth, so those are `#alloc`.
- `#c_source("path/*.c", include = ..., define = ...)` compiles C with the program, cached by hash, so Box3D's sources can be built by pomar itself with no CMake. `#library` names a system library.
- Variadic C functions cannot be extern; none of the calls below is variadic.

## What Box3D's API asks at this revision (include/box3d/types.h, box3d.h)
- Ids (`b3WorldId`, `b3BodyId`, `b3ShapeId`, `b3JointId`) are small structs of integers: they cross by value.
- `b3WorldDef`, `b3BodyDef`, `b3ShapeDef`, `b3WheelJointDef` are returned by value from `b3Default*Def()` and passed by pointer to `b3Create*`. They hold an enum (`b3BodyDef.type`), `void* userData`, callback pointers (`b3EnqueueTaskCallback*`, `b3FrictionCallback*`) and `int internalValue`. The independent review of the kickoff sheet feared the enum and pointers; per the spec, a pointer field crosses as `?*u8` or `?*#unsafe fn(...)`, and an enum field can be mirrored as `i32` (C's enum is an `int` on x86-64 SysV) since pomar does not see C's type, only its layout. The test proves the layout by reading each default definition through pomar and comparing every field with what C reads (an adapter-free check is possible: a small `#c_source` test helper that returns `sizeof` and `offsetof` per field is test-only, not adapter).
- `math_functions.h` holds 84 `B3_INLINE` functions (`b3MakeRot`, vector and quaternion helpers): they are not symbols, so they are written in pomar (or taken from `std/vecmath`) rather than bound.
- Wheel joint getters exist for spin speed, torque, steering angle and the spring settings; there is no `b3WheelJoint_GetTranslation`, so travel comes from the two bodies' transforms and the local frames (`b3Joint_GetLocalFrameA/B`), as W planned.

## Approach
1. **Source into the build.** Box3D's source at the pin is reachable from the module that binds it, built either by `#c_source` with Box3D's include path and defines, or by CMake into a static library that `#library` links. Recommended: a git submodule at the pinned commit, compiled by `#c_source`, because the pin then lives in git, pomar caches the objects, and no second build system enters the repo. The submodule's licence is annotated in REUSE.toml with MIT in LICENSES/ (D-JO7PNQYUUANSDMVD). Decided at execute's start, recorded as a decision.
2. **Binding module.** Mirrors of the ids and of the four definitions, extern declarations for the calls below with `#link("b3...")`, and nothing else. A safe pomar layer above it is W's (the wheel seam), not this slice's.
   Calls: `b3DefaultWorldDef`, `b3CreateWorld`, `b3DestroyWorld`, `b3World_Step`, `b3DefaultBodyDef`, `b3CreateBody`, `b3Body_GetPosition`, `b3Body_GetRotation` or `b3Body_GetTransform`, `b3Body_GetLinearVelocity`, `b3Body_SetMassData`, `b3DefaultShapeDef`, `b3MakeBoxHull` with `b3CreateHullShape` for boxes, `b3CreateSphereShape` (or a cylinder hull) for the wheel, `b3DefaultWheelJointDef`, `b3CreateWheelJoint`, the wheel joint's spring, motor and spin getters and setters, `b3Joint_GetLocalFrameA/B`.
3. **Adapter, only if forced.** A C file of its own, each function a line or two, with a comment naming the pomar rule it works around. Expected cases: none from the spec; candidates are an inline helper the binding cannot avoid and Box3D's task callbacks if its default single-threaded path needs them set. Each one goes into the slice's learning (D-75UCGDI4NJ6HMGKU).
4. **The proof test** (`pomar test`, headless):
   - Layout: every field of each default definition read through pomar equals C's (by the test helper above).
   - World: gravity -9.81 m/s2 on y, one worker, step 1/60 with 4 sub-steps (W's defaults).
   - Bodies: a static ground box; a dynamic chassis box with explicit mass data set after its shapes (S2's finding: Box3D drops a mass override when a shape is added); four wheel bodies with `allowFastRotation`, joined by wheel joints whose frames follow W's design (suspension along frame A's x, spin about frame B's z), symmetric so the car settles level.
   - Settle: after 3 s the chassis is still (speed < 0.01 m/s) and its height is within 20 % of the sag predicted from the spring acting on the joint's reduced mass (W's source 2), the same check as W1.1.
   - Motor: with a spin target and a torque limit on the wheels, the spin speed read back reaches the target within 5 %, and the chassis moves along +z.
   - Teardown: the world is destroyed, and a second world built the same way gives the same final transforms bit for bit (determinism, D-F3G7J4PTL2L7V7IN).
5. **CI.** The pomar CI job from S1 builds Box3D through the same path and runs the test. The compile time of Box3D under `#c_source`, cold and cached, is measured for the learning.

## Carried from the Goose line's W design (U-I4HYVZ3DFSQPMYEO), to confirm here only as far as the proof needs
- The solver's axes: the wheel slides along frame A's x, spins about frame B's z, steers about A's x. Box3D's own docs and `Driving` sample agree; Goose's wrapper comment did not (a Goose fact, not carried).
- The suspension spring acts on the joint's reduced mass (about the wheel's), so the hertz set is not the body's frequency.
- Wheels need `allowFastRotation`, else spin clamps at 0.25 pi / dt.
- `b3GetWheelJointForce` (behind `b3Joint_GetConstraintForce`) is written for the old axis convention; the proof asserts nothing through it.

## Alternatives considered
- **CMake builds Box3D into a static library, linked with `#library`:** works, but `#library` takes names, not paths, so the library's folder has to reach the linker by environment, and a second build system enters the repo. Kept as the fallback if `#c_source` cannot build Box3D (SIMD flags, per-file defines).
- **Box3D fetched by digest into a cache, like the assets:** keeps it out of the repo, but `#c_source` paths are relative to the module, so the build would need a generated path; a submodule is the plainer pin for code (the assets stay fetched because of their licence).
- **A C layer over Box3D like Goose's `goose_physics`** (502 functions): rejected; D-75UCGDI4NJ6HMGKU allows an adapter only where the ABI needs one, and a full layer would hide exactly the FFI evidence the evaluation wants.
- **Box3D double precision:** out; Goose's package is single precision, so parity rules it out (D-DD5YX23AM4W3IDTS keeps the course near the origin instead).

## Risks & open questions
- Box3D's SIMD path may need compiler flags `#c_source` passes through `define` only; if it needs `-m` flags, the fallback above applies.
- Box3D starts worker threads only through the task callbacks; with them unset it runs single-threaded. Goose's package started its own workers: whether that changes results is a parity point for W9 (1 worker against 4).
- `b3MakeBoxHull` returns a `b3BoxHull` by value; whether it holds offsets or pointers into itself decides if a pomar copy stays valid. Read collision.h before binding it.
- An enum mirrored as `i32` is a promise pomar cannot check; the layout test is what holds it, and it must run on every Box3D bump.
- If a definition does not cross at all, the evidence goes to the lead before an adapter grows past the minimum.
