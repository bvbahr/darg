---
status: accepted
date: 2026-12-17
read_if:
  - a test needs a physics binding's private names
  - changing what check-imports admits under physics/
refs:
  - tools/check-imports.py
  - physics/box3d_test.pmr
---

# D-GAV56FW7GCVFGKDM A physics module may have a test sibling that brings nothing foreign

## Context
A test had to read back what Box3D installs against the binding's own prediction, which only the binding's private names expose. Widening the binding's public API for a test would let the simulation reach them too, and check-imports refuses anything under physics/ it has not reviewed.

## Decision
A physics module's `_test.pmr` sibling is admitted when it brings nothing foreign: reviewed imports only, no extern, no library, no C source and no symlink. A file named exactly `_test.pmr` is no test file, as pomar names one only with a stem before `_test`.

## Why
A sibling sees the module's private names, so the binding's public API stays the simulation's contract. The alternatives were a public accessor (it widens the API for one test) or a second reviewed binding module (more surface for the review to carry). The narrow rules keep the sibling from becoming a back door for foreign code.

## Consequences
A test reads private binding state without a public name. Each new kind of thing a sibling wants (an extern, a library) is refused until the rules are reopened here. L-7PLFZZXXJPJN5KR3 holds the reading of pomar's test-file rule.
