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
Slice S3 (the proving ground) was delivered in five pull requests (#13, #19, #20, #21 and #28), each after astra reviews, the last the seam mesh. Each dimension is split into what pomar causes and what a library causes (D-ZGDPJIVDXUXGOJBF). Everything here is from the slice's Evidence and Log or a record it cites; nothing was timed or counted for this learning, and where a thing was not measured it says so.

- **Toolchain.**
  - pomar: the import check reads src/sim and src/content only, so file reads live in src/loader and a content test that needs a file moves there.  - Libraries: every Box3D call S3 needed was in the pinned revision, and binding them was the work (the mesh, the collecting queries, the kinematic setters and the log function). Build times were not measured.
- **Development friction.**
  - pomar: the language restrictions met are in L-K73TE4YXGC5QXIZR; their cost was not measured. An enum equality that calls itself passes the checker and overflows the stack at run time.
  - Libraries: Box3D's silent clamps, renormalised quaternions and half-edge counts were found in review and testing (L-GAL4KD6JLOPY274P, L-YA2VGQBOUNMWO54Z). The targets went through four astra reviews and a merge check before their speed and turn limits were checked on what the solver computes (slice Evidence, fourth PR).
- **FFI.**
  - pomar: still no adapter. Collecting ray casts and overlap queries, per-triangle surfaces, a mesh definition mirrored whole, kinematic transforms and a log function crossed as plain externs and callbacks with a context pointer (L-S7IEORB26JTANVJB). A layout test remains the only guard for a mirrored struct.
  - Libraries: Box3D's mesh data is destroyed after the world, and it logs to printf (L-YA2VGQBOUNMWO54Z). SDL's mouse and wheel behaviour needed device-facing care no headless test sees (L-NBNBN33Z6XFN2BRJ).
- **Correctness.**
  - pomar: the type system's refusals were met as errors before a run; the self-calling equality on an enum is the one slip the checker let through (L-K73TE4YXGC5QXIZR).
  - Libraries, the seam: with the course as boxes the 20 measurable seams strayed 45 to 71 mm, and a two-box fixture swept over 48 phases of one step strayed 44.8 to 261 mm (L-EO4OK2VXBY6AJQWK). With each paved region one welded mesh the acceptance test, over the 23 shipped seams, holds 3 mm, and task U-XU6W6FQX4RFZOS2E's Evidence (PR #28) records its worst as 0.062 mm. The criterion was first reported not met, the DESIGN's fallback cured none of the 20, and it was met by a superseding decision the owner approved (D-BI2B7SFTJORIACPV), not by relaxing 3 mm.
  - Libraries, other: a faceted hull wheel does not roll steadily at 14 m/s (L-YR5AMCZ46AOVBS4O); a wheel settles 5 mm lower on a box than on a mesh triangle (L-SJEBDN3QFM4VTTGN). Friction by the callback's product: see L-CVLJAZV4DUQRVOVS for what was measured on boxes, on a mesh fixture and in the shipped test.
- **Performance.**
  - pomar: authored-content limits are checked before allocation, and each build runs in an arena that fails at its cap, so memory is a bound the tests hold; the shipped course loads in 1.3 MB of its 4 MB (slice Evidence). Frame time was not measured in S3 (L-LU2CLSSDKTKH7B4P for the renderer spike).
  - Libraries: Box3D's step cost was not measured in S3; the only step time on record is the binding proof's, L-YX6ZUXSKCVDXM2D6.

## Why it matters
It is the slice's share of the evaluation, drawn from the slice's Evidence and not from memory, as D-ZGDPJIVDXUXGOJBF asks, with its gaps (build times, language cost, step cost, frame time) named so a later evaluation does not read them as zero.
