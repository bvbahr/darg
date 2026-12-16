---
date: 2026-12-16
read_if:
  - you write the evaluation of pomar
  - you plan a slice that builds content, a Box3D world or a drawing in pomar
refs:
  - src/loader/world_files_test.pmr#test_a_wheel_rolls_over_every_shipped_seam_within_three_millimetres
  - src/sim/course_build.pmr#build
  - src/stage/hull.pmr#hull_triangles
  - physics/box3d.pmr
---

# L-NQILHZ564BPSQZEC S3's evidence on the five dimensions: the proving ground in pomar and Box3D

## Observation
Slice S3 (the proving ground) closed with 637 tests in src and 89 in the binding, in five pull requests, each reviewed by astra, the last the seam mesh. Each dimension is split into what pomar causes and what a library causes (D-ZGDPJIVDXUXGOJBF).

- **Toolchain.**
  - pomar: nothing new broke. tools/pomar test src runs the whole suite, world builds and 23 seam rolls included, in about 10 s from a warm cache. A test links the Box3D archive, so the archive has to be built before the first test in a fresh checkout, which physics/box3d.sh does and the bare test command does not: the link fails with the missing archive named. The import check reads src/sim and src/content only, so file reads live in src/loader and a content test that needs a file moves there.
  - Libraries: Box3D's build and the pin cost nothing in S3; every Box3D call it needed was in the pinned revision, and binding them was the work.
- **Development friction.**
  - pomar: a fast loop of compile errors that name the fix; the costs were learned once each (L-K73TE4YXGC5QXIZR). An enum equality that calls itself passes the checker and overflows the stack at run time, which is the one cost that is not a compile error.
  - Libraries: Box3D's silent clamps, renormalised quaternions and half-edge counts cost review rounds, not language rounds (L-GAL4KD6JLOPY274P, L-YA2VGQBOUNMWO54Z). It took four astra reviews of the targets before their speed and turn limits were checked on what the solver computes.
- **FFI.**
  - pomar: still no adapter. Collecting ray casts and overlap queries, per-triangle surfaces, a mesh definition mirrored whole, kinematic transforms and a log function crossed as plain externs and callbacks with a context pointer (L-S7IEORB26JTANVJB). A layout test remains the only guard for a mirrored struct.
  - Libraries: Box3D's mesh data is destroyed after the world, and it logs to printf (L-YA2VGQBOUNMWO54Z). SDL's mouse and wheel behaviour needed device-facing care no headless test sees (L-NBNBN33Z6XFN2BRJ).
- **Correctness.**
  - pomar: the checker caught slips before a run, and the language's refusals (ownership, closed structs) kept the loaders honest; the self-calling equality on an enum is its one gap.
  - Libraries: butted boxes throw a fast sphere 45 to 260 mm at a seam and one welded mesh per paved region does not (0.062 mm worst of 23 seams, against 3 mm required; L-EO4OK2VXBY6AJQWK, D-BI2B7SFTJORIACPV); a faceted hull wheel does not roll steadily at 14 m/s (L-YR5AMCZ46AOVBS4O); a wheel settles 5 mm lower on a box than on a mesh triangle (L-SJEBDN3QFM4VTTGN). Friction by the callback's product follows the rule within 0.6 % on boxes and 2 % on a mesh (L-CVLJAZV4DUQRVOVS).
  - The seam criterion was first reported not met and the fallback in the DESIGN could not meet it either, so it was met by a superseding decision the owner approved, not by relaxing 3 mm. The measurements, not the language, decided it.
- **Performance.**
  - pomar: authored-content limits are checked before allocation, and each build runs in a sized arena that fails at its cap, so memory is a bound the tests hold (the shipped course loads in 1.3 MB of its 4 MB, and builds within its world bytes). No frame time was measured in S3: the drawing is a few meshes uploaded once, and frame time belongs to the driver (L-LU2CLSSDKTKH7B4P).
  - Libraries: a seam sweep of 48 phases and 20 seams runs inside the ordinary suite, so Box3D's step cost does not show; the step time of a vehicle's world is L-YX6ZUXSKCVDXM2D6's.

## Why it matters
It is the slice's share of the evaluation, drawn from the evidence and not from memory, as D-ZGDPJIVDXUXGOJBF asks. The finding that pomar-side costs were naming and layout rules learned once, while the heavy costs were Box3D's own behaviours, is the one to carry into S4, which adds a vehicle to this world.
