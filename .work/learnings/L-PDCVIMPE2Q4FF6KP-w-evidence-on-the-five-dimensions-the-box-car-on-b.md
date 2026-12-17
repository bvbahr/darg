---
date: 2026-12-17
read_if:
  - you compare the languages on the toolchain, development friction, FFI, correctness or performance
  - you write the evaluation of C3
refs:
  - toolchain/sim-boundary.json
  - src/box_car/wheel.c3
  - src/tests/physics_contact_tests.c3
---

# L-PDCVIMPE2Q4FF6KP W evidence on the five dimensions: the box car on Box3D wheel joints in C3

## Observation
W evidence on the five dimensions: the box car on four Box3D wheel joints, its harness and scenarios W0 to W12, in C3 0.8.7, over thirteen pull requests. Each finding says whether C3 or something else causes it. The Goose line ran the same scenarios through goose_physics; its figures are the gates' references, not a measure of either language's cost, and no cost comparison is claimed.

Toolchain. The box car is about 2.3k lines and its scenario and helper tests about 6.1k. On this host the tests target (431 tests) takes 31 s and the sources' tests (107, every friction-dependent scenario) 138 s of wall time for the whole task, build included, from one run each. The pre-commit hook runs the whole check, which takes minutes and outlasts an agent's tool timeout, so commits ran in the background (darg's hook and checks, B-Y2UDTWYPDHOPOYDG, not C3).

Development friction. The language's traps each cost one edit (L-QTQKK5O7TPOD7AMQ): a missing largest-int constant, public aliases colliding, `std::math` names shadowing the binding's, and a test runner that hides a passing test's output. Most of the slice's work was physics and porting, not the language: the conventions a Goose scenario hides (a steer's sign, a tangent scaled not an angle, a sentinel of 0) were found by review and by tests (L-WDHTU3ZXSUUE2BVD), and every gate was shown to fail with a bug put back.

FFI. W added to the audited list the contact data a load is read from (the body's contact capacity and data, with manifold mirrors each held by a layout test), fast rotation and the body's shapes, with no adapter and no C shim; the list, shared with the other slices of the wave, grew from 100 names to 110 over the slice. The one wrong reading was Box3D's own: its wheel-joint constraint-force getter is faulty (L-XN23I7UYPX336U6C), not an ABI fault.

Correctness. Every carried Goose gate holds at its threshold. Each Goose claim on Box3D held through C3's binding or was refined, the one figure not reproduced being one Goose's own current run does not reproduce either (L-72ESYVBJNE5OYXOX). Two runs, and 1 against 4 workers, agree bit for bit in every transform component over a 14 s drive and a 400-box pile, compared through bit patterns so +0 and -0 differ.

Performance. Not measured: no step cost was isolated, and the suites' times above include building. The step's cost arrives with the 4x4 in S4.

## Why it matters
For the C3 evaluation (D-UJCKJY3HR4YHVRY7): reaching Box3D's wheel joint from C3 cost nothing beyond B's binding and ten listed calls, and the language cost only one-edit traps; the slice's effort went into physics parity, which any language on this line would pay.
