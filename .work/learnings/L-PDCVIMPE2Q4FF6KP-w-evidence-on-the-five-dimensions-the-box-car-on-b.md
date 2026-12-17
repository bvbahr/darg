---
date: 2026-12-17
read_if:
  - you compare the languages on the toolchain, development friction, FFI, correctness or performance
  - you write the evaluation of C3
refs:
  - toolchain/sim-boundary.json
  - src/sim/vehicle/wheel.c3
  - src/tests/physics_contact_tests.c3
---

# L-PDCVIMPE2Q4FF6KP W evidence on the five dimensions: the box car on Box3D wheel joints in C3

## Observation
W evidence on the five dimensions: the box car on four Box3D wheel joints, its harness and scenarios W0 to W12, in C3 0.8.7, over thirteen pull requests. Each finding says whether C3 or something else causes it. The Goose line ran the same scenarios through goose_physics; its figures are the gates' references, not a measure of either language's cost, and no cost comparison is claimed.

Toolchain. The box car is about 2.3k lines and its scenario and helper tests about 6.1k. On this host the tests target (431 tests) takes 31 s and the sources' tests (107, among them every scenario whose gate reads the tyre's friction) 138 s of wall time for the whole task, build included, from one run each. The pre-commit hook runs the whole check, which takes minutes and outlasts an agent's tool timeout, so commits ran in the background (darg's hook and checks, B-Y2UDTWYPDHOPOYDG, not C3).

Development friction. The language's traps each cost one edit (L-QTQKK5O7TPOD7AMQ): a type's limit spelt `int::max` and not `int.max`, which was first taken for a missing limit, public aliases colliding, `std::math` names shadowing the binding's, and a test runner that hides a passing test's output. Most of the slice's work was physics and porting, not the language: the conventions a Goose scenario hides (a steer's sign, a tangent scaled not an angle, a sentinel of 0) were found by review and by tests (L-WDHTU3ZXSUUE2BVD). Nearly every gate was shown to fail with a bug put back; a few were not isolated by an ablation, among them W6.1's speed after the ridge (a bug strong enough to move it fails the hub's rise first) and the 0.08 m crossing's 0.1 s settle, which only a trace made by hand holds.

FFI. W kept six names on the audited list beyond B's binding, with no adapter and no C shim: the contact data a load is read from (the body's contact capacity and data, with manifold mirrors each held by a layout test), fast rotation (allowing it and reading it back), and reading back a joint's constraint tuning and a shape's surface material. The list is shared with the wave's other slices, and the body's shapes and the offset box hull on it came from another slice. W bound the constraint-force getter too and unbound it again. The one wrong reading was Box3D's own: its wheel-joint constraint-force getter is faulty (L-XN23I7UYPX336U6C), not an ABI fault.

Correctness. Every carried Goose gate holds at its threshold. Of the Goose claims on Box3D that W tested, all held through C3's binding but two; some halves were not tested and are not counted (whether the joint's own separation includes the travel, yaw rate times speed overstating a slide, the 32-gon under drive, the 16- and 8-gon on a slope; L-F5UDW75KMBPHCLHJ, L-MJPM7WHP2GNTEUGZ, L-YQN2FO75MEMOFLG6). The two exceptions: the force getter is faulty rather than stale, shown from Box3D's source and a probe and no longer by a test (L-XN23I7UYPX336U6C), and one curvature figure Goose's own current run does not reproduce either (L-72ESYVBJNE5OYXOX). The 14 s drive, run twice and with 1 against 4 workers, agrees bit for bit in every component of every body's transform at every sample, asserted, compared through bit patterns so +0 and -0 differ. The 400-box pile compares only the final transforms of three runs, and its agreement (none apart) is measured, not asserted.

Performance. Not measured: no step cost was isolated, and the suites' times above include building. The step's cost arrives with the 4x4 in S4.

## Why it matters
For the C3 evaluation (D-UJCKJY3HR4YHVRY7): reaching Box3D's wheel joint from C3 cost nothing beyond B's binding and six listed calls, and the language cost only one-edit traps; the slice's effort went into physics parity, which any language on this line would pay.
