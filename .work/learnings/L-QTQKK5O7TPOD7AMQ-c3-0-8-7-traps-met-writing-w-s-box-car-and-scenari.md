---
date: 2026-12-17
read_if:
  - you write C3
  - you write the evaluation of C3
  - a test's printed figures do not show
refs:
  - mise-tasks/test-sources
---

# L-QTQKK5O7TPOD7AMQ C3 0.8.7 traps met writing W's box car and scenarios

## Observation
Traps met in C3 0.8.7 while writing the box car, its harness and W0 to W12, each shown by a compile error or by a test run:
- A type's limit is a path, `int::max` as `float::max` (L-5TOG5ZZNBVU6OMAI): `int.max` is an error naming a missing member, and W first took that for no limit at all and declared a constant of its own, since removed.
- An `alias` is public to every importer, so two modules aliasing one name collide in a third that imports both; alias only in the module that uses it.
- `import std::math` makes `Vec3` and `Quat` ambiguous with the physics binding's in that file; qualify them with the binding's module.
- c3c's test runner captures a passing test's output, so a scenario's measured figures show only under `--test-show-output`; the mise test tasks forward arguments after `--` to it.

## Why it matters
Each cost an edit, none a design change or a wrong result. The last decides how a measured-only figure is read: a run without the flag shows the verdicts and none of the figures printed beside them.
