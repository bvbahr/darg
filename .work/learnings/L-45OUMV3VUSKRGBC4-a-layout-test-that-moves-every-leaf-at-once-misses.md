---
date: 2026-12-16
read_if:
  - you mirror a C struct in pomar
  - you bump Box3D
refs:
  - physics/binding_test.pmr#check_each_leaf
  - physics/probe/layout_probe.c
---

# L-45OUMV3VUSKRGBC4 A layout test that moves every leaf at once misses swapped flags: pomar's mirrors of C definitions need one-leaf-at-a-time checks

## Observation
- Setting every leaf of a definition to a distinct value and reading it back through C by field name did not catch two swapped bool fields, because two flags with one default flip to the same value together. Moving each leaf alone did, and breaking the mirror on purpose fails the test.
- The enum as `i32` is a promise the compiler cannot check; a size guard in the C probe holds it.

## Why it matters
Evidence for the evaluation's correctness dimension, pomar's side only. A mirror of a C definition is proved by one-at-a-time moves, and has to run again on every Box3D bump.
