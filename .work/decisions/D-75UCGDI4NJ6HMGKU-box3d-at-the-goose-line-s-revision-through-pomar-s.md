---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you bind, bump or call Box3D
  - you add C glue to darg
refs:
  - pomarlang:doc/spec/ffi.md
---

# D-75UCGDI4NJ6HMGKU Box3D at the Goose line's revision, through pomar's extern, with a thin C adapter where the ABI needs one

## Context
pomar has no physics package. It calls C through extern, and can link libraries and compile C glue. Box3D's step and wheel-joint calls have plain prototypes, but its body and world definitions hold an enum field and pointers, which pomar's by-value struct rules may not accept (independent review of the kickoff sheet).

## Decision
The pomar line uses Box3D at the revision the Goose line pins, bound through pomar's extern, with a thin C adapter allowed where the ABI needs one. A small world, body, wheel-joint and step test proves the binding before vehicle work builds on it.

## Why
The same engine at the same revision leaves the language and its bindings as the difference. A thin adapter keeps an ABI corner from blocking the milestone, and each place it is needed is evidence on pomar's FFI.

## Consequences
- Every C adapter function is the minimum to cross the ABI, and is named in a learning for the evaluation.
- Box3D's contact filters and pre-solve callbacks are reachable in principle here, unlike through Goose's package; using them is a new decision, as it would break parity with the Goose line.
- The wheel-joint baseline decision holds on this line unchanged.
