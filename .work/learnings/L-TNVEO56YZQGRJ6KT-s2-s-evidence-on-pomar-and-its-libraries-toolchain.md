---
date: 2026-12-16
read_if:
  - you write the evaluation of pomar
  - you judge pomar's cost against another language
refs:
  - src/content/tar.pmr
  - src/content/glb.pmr
  - src/assets/pack_test.pmr
  - src/sim/rigid_body.pmr
  - physics/box3d.pmr#body_takes_mass
  - mise-tasks/capture
---

# L-TNVEO56YZQGRJ6KT S2's evidence on pomar and its libraries: toolchain, friction, FFI, correctness and performance

## Observation
Six PRs (#12, #15, #16, #22, #23, #26) delivered the pins and verified fetch, the GLB and tar readers, the assembly against skelly's golden, the chassis read back through Box3D, and the orbit view with a CI framebuffer read-back; 585 tests pass on the real fetched pack. Each dimension separates pomar (language, std, compiler) from the libraries it called.

Toolchain
- pomar: std has no SHA-256, so a test matches an archive entry by CRC-32 and length (L-CX5FZW2CLUG6IQUQ); std has no fma or 128-bit integer either (L-3N4AVYYDKHPOP5PS), while std/bin and gzip were enough for the readers. `pomar test --run` with no match passes with "0 passed", so a test selected by name prefix passes silently if renamed, and a test folder below src cannot be tested alone.
- libraries: Box3D builds as an archive the binding links (L-D7P4YRP35IE64ZGI); nothing new in S2.

Friction
- pomar: names are package-wide, so shared test setup needs a module of its own, and a test of X cannot import a module that imports X; the first error batch stops further checks, so fixes arrive in waves. Most other slips are compile errors that name the fix, already recorded in L-AW2FYPJ4AN6OMJFC; a line starting with an operator is a silent hazard (L-L4QOBY5Y7ZUK4JIV). A wholesale rewrite of a test file's tail once dropped tests, which a diff of the test list would have shown.
- Review rounds: in #12 and #16 they were mostly facts read once (L-DQOAUKJRYRUWI3BL), not language trouble. #22's six rounds were binding work apart from that: mass arithmetic, shape coverage and fixture enforcement (FFI, below).

FFI
- Box3D: its mass update semantics are L-TZDGHK2MIBRSVCAG. The chassis hand-off needed no new binding call, but the binding itself changed substantially during review (a checked mass setter, a step-for-step replay of Box3D's mass update, exact inertia checks), per D-PQ5SAHZVM73KPKU7.
- SDL3 and GL: the draw findings (L-JFYXUXVXGNJUWVD2) concern GL, not pomar.

Correctness
- A mutation test that first asserts the mutation applied found a wrong expectation twice. Summing inertia in f32 drifted past 0.5 % over 742 boxes where f64 matched skelly.

Performance (debug builds, a headless test arena, the assembly's scale only)
- Parsing vehicles.json and the 56 GLBs took tens of milliseconds; assembling the 4x4 well under a second.
- Loading classic_4x4's look took 4.4 MB and about 17,600 allocations, not counting the archive's own arena (src/assets/vehicle_look.pmr#PACK_BYTES).
- 742 hulls built with the mass update off took 0.04 s and with it on 0.12 s; 4000 on took 2.25 s, the replay reading n^2/2 shapes.
- The capture run draws on llvmpipe at a scripted fixed clock of 144 Hz (mise run capture): that is simulated timing, not measured throughput. Frame cost and physics stepping at S4's scale are still unmeasured.

## Why it matters
Evidence for the evaluation, keeping pomar's gaps (std digest, test filter, name rules) apart from the libraries' behaviour (Box3D's mass update, GL's front face), and keeping measured costs apart from simulated timing.
