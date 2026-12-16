---
date: 2026-12-16
read_if:
  - extending the Box3D binding, bumping the C3 compiler or Box3D, or judging how C3 handled the C boundary
refs:
  - src/physics/calls.c3
---

# L-HDCK24YVWPRSOLAW Binding Box3D in C3 cost no adapter and a young compiler's surprises

## Observation
Binding Box3D at f555ee42 in C3 0.8.7 cost no adapter: every call is an `extern fn ... @cname("b3...")`, the small structs (vectors, quaternions, transforms, ids, mass data) cross by value and the definitions the creation calls take cross by pointer, so the C of ours in the build is test-only (`physics/probe`) and the game's binary links none of it. The binding is 436 lines as c3fmt sets them (`types.c3` 308, `calls.c3` 114, `friction.c3` 14) for 84 calls and 28 types; the tests that hold it are 825 lines of C3 and 287 of C. Box3D builds from its own CMake in about 3 s wall (26 s of CPU) into a 1.4 MB static library; the test target then compiles and links in a few seconds more. The ABI held in every class tried: 12-byte vectors, 16-byte quaternions, 28-byte transforms, 52-byte mass data, the id structs of an int and two shorts, and the large definitions returned by value.

What surprised, in the order it cost time:
- c3c 0.8.7 is not the c3c the documentation describes in places: the extern attribute is `@cname`, type size and alignment are `Foo::size` and `Foo::alignment`, member offsets come from `$Type::members`, an enum member is `BodyType.DYNAMIC`, and `c-sources` takes a directory pattern (`physics/probe/**`), not a file glob.
- A function of another module needs its module prefix (`physics::create_world`); only a type needs none. A module that imports both `std::math` and `darg::physics` sees two `Vec3` and two `Quat`, and has to alias the one it means.
- A struct compare by bytes fails on padding: a nested struct's padding is not what `b3Default*` wrote, so the default-definition test compares field by field.
- A layout test that pairs C3 and C fields by position and compares only sizes and offsets misses two fields of one type swapped (a mirror with `linear_damping` and `angular_damping` exchanged passed). The probe therefore also emits each field's name from the same X-macro that gives its offset, and the test holds the C3 member's name to it (camel case to snake case, and the body definition's `type` to `body_type`).
- `-C` (the check task's compile) parses and checks but compiles and links no C, so a missing symbol or a broken probe shows only in the test build.
- The toolchain needs `cmake`, `g++` and `make` besides the C compiler: Box3D's project declares C++.
- Under the pre-commit hook the checked copy has no `.git` and no submodule, so the pin check takes the gitlink from `DARG_BOX3D_GITLINK` and the hook unpacks the submodule's revision into the copy (pomar's L-CGUCS3W43FKCOZMN again).

## Why it matters
The milestone's main FFI risk is cleared for what W, S3 and S4 call: world, body, shapes, wheel joint, step and friction mixing. The next binding to extend (meshes, ray casts, contact data) costs a declaration and a layout line each, and the layout test fails when a Box3D bump changes one of them. What the C3 evaluation weighs is the compiler's youth, not the FFI: the 0.8.7 surprises above are its price, and each was found by a compile error naming it, none by a wrong result at run time.
