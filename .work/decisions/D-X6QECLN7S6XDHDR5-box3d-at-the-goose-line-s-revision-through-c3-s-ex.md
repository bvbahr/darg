---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you bind, build, bump or call Box3D
  - you add C glue to darg
refs:
  - c3c:README.md
---

# D-X6QECLN7S6XDHDR5 Box3D at the Goose line's revision through C3's extern, built by its own CMake as on the pomar line

## Context
The Goose and pomar lines both run Box3D at the revision the Goose line pins; pomar builds it with Box3D's own CMake in single precision, as a static library and with floating-point contraction off. c3lang/vendor has no Box3D binding, and a C3 project could compile Box3D's C sources itself (owner, C3 kickoff sheet, questions physics and box3d-build).

## Decision
- The C3 line uses Box3D at the Goose line's revision, bound through C3's extern functions, with a thin C adapter allowed where the ABI needs one.
- Box3D is built from its pinned submodule by its own CMake with pomar's configuration, from a mise file task, and C3 links the static library.
- Layout and by-value round-trip tests, and a small world, body, wheel-joint and step test, prove the binding before vehicle work builds on it.

## Why
The same engine at the same revision, built the same way, leaves the language and its binding as the difference between the lines.

## Consequences
- Every C adapter function is the minimum to cross the ABI, and is named in a learning for the evaluation.
- Building Box3D through c3c instead is a new decision, made only with evidence that its results match.
- The wheel-joint baseline decision holds on this line unchanged.
