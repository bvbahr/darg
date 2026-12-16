---
date: 2026-12-16
read_if:
  - you write pomar code that binds C or builds values of a module's own type
  - you write the evaluation of pomar
refs:
  - physics/binding_test.pmr#Car.build
---

# L-AW2FYPJ4AN6OMJFC pomar friction in the binding slice: constructors, mut marks and alloc propagation are compile errors with the fix named

## Observation
- A function returning a type of its own module must be declared `fn Type.make`; `mut` goes on every `*mut` argument passed on; `#alloc` runs through every caller up to the test.
- Each is a compile error that names the fix, so each cost one round of edits. Field access on an extern call result is refused (`#unsafe` marks only the call), so the result is bound first.

## Why it matters
Evidence for the evaluation's friction dimension, pomar's side only: the language steers by errors, and the cost was rounds of edits, not lost time.
