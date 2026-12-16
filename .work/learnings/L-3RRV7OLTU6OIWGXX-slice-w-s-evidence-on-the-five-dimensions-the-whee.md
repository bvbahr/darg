---
date: 2026-12-16
read_if:
  - you write the evaluation of pomar
  - you plan a slice that drives Box3D wheel joints from pomar
refs:
  - src/sim/goose_parity_test.pmr
  - src/sim/wheel_overlap_test.pmr
  - physics/worker_callback_test.pmr
---

# L-3RRV7OLTU6OIWGXX Slice W's evidence on the five dimensions: the wheel joint fixture in pomar and Box3D

## Observation
Slice W (the wheel joint fixture) was delivered as the first pull request (import boundary, world settings, handbrake), W0 to W4 (3ed7de0), W5 to W7 (#36) and W8 to W12 (#33), each after astra reviews. Each dimension separates pomar (language, std, compiler) from Box3D (D-ZGDPJIVDXUXGOJBF). It rests on the slice's Evidence and Log and the records they cite; nothing was timed for this learning and the gaps are named.

- **Toolchain.**
  - pomar: a relative import may leave the project folder, so physics/ is a project of its own (see the record on the import boundary); the sim's import check needed the compiler's emitted C as its backstop because a copied lexer drifted six times. The first PR's CI had to build Box3D before the headless tests, since the sim's tests now link it.
  - Box3D: built as an archive by mise-tasks/box3d; nothing new.
- **Development friction.**
  - pomar: the checker's rules (no bare bool arguments, constructors named Type.fn, a let mut never changed, a block's return leaving the function) cost edits but were caught before a run; a test file shares its module's names but needs its own imports, and #alloc and #unsafe must mark every call that reaches them, tests included. The friction itself was not measured.
  - Box3D: the largest cost was finding what the solver does, not writing the calls: the joint's spring is a soft constraint on the reduced mass, the spin motor is applied twice when steering is off, and the motor setters do not wake a sleeping body (L-HPUD5ELI44L7FVME, L-IC5C5BYVPS33XTCL).
- **FFI.**
  - pomar: no new layout was needed beyond four calls; ids, vectors and a function pointer field crossed as declared, and the friction callback is a plain fn assigned to an optional unsafe function field with no cast (L-7PLFZZXXJPJN5KR3).
  - Box3D: b3GetWheelJointForce is wrong for the pinned revision (L-YRNVVLHQ2WIMWLGR), so wheel load and slip come from contact impulses and transforms, not from that call.
- **Correctness.**
  - pomar: the product friction callback matched its prediction within 0.1 m/s over 0.5 s on the first PR, and on a mesh fixture within 2 % (L-CVLJAZV4DUQRVOVS); the same script run twice gave bit-identical transforms.
  - Box3D, against the Goose line's run on the same revision: the parity run on the Goose spec (src/sim/goose_parity_test.pmr) prints each figure beside the Goose run's, and two differences are on record: the rest sink (1.1 mm against 0.7 mm, unexplained: B-XB6XZPM3RJ3DGBER) and on the 1/15 s, one-sub-step upper stop (0.135 m against 0.105 m, L-YG7XVFU5AX3QKQYT). The joint wheels understeer before their limit: W5.3 reaches 0.61 and W7 0.78 of the limit where the design asked 0.8 (L-RGJ7VACAYVPQBW65, B-L3HK454RCCO2OZDB); with continuous collision on, the car neither climbs nor stops at W11's step (L-EXZBBRIBBKAELEOF). None of these argues for cast-based wheels on its own, and the questions are the owner's.
- **Performance.**
  - pomar: not measured by this slice. The friction callback is one multiply and its emitted C calls nothing.
  - Box3D: four workers ran a 400-box, 2400-contact pile with bodies bit-identical to one worker (L-P3Z7CTGBHXITJHEO), but the shipped callback's thread use is not shown (B-UBFDDGFT2CRZ42RS); the step time on record is the binding proof's (L-YX6ZUXSKCVDXM2D6). The shipped world uses one worker.

## Why it matters
It is the slice's share of the evaluation, with pomar's gaps kept apart from Box3D's behaviour and measured figures apart from unmeasured ones, set against the Goose line's run where the Log gives a comparison, so a later reader does not read an unmeasured dimension as zero.
