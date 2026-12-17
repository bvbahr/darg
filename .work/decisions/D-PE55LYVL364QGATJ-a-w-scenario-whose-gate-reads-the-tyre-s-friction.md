---
status: accepted
date: 2026-12-17
read_if:
  - you place a W scenario in a test target
refs:
  - src/sources_tests/support.c3
  - src/box_car/tyre.c3#friction
---

# D-PE55LYVL364QGATJ A W scenario whose gate reads the tyre's friction runs among the sources' tests on the pinned tyre

## Context
The tyre's friction is read from skelly's pinned content (D-G56RCNKVLOCELJNC), which only the sources' test target reaches; the plain tests target needs no cache.

## Decision
A scenario whose gate depends on the tyre's friction runs among the sources' tests, on the pinned tyre: W1 (the slope's hold), W2, W3, W5, W7, W10, W11 and W12. W6, W8 and W9 run there too, so the car they judge is the car the other drive scenarios judge, though the landing's gates read no friction. W0 runs in the tests target, as nothing in it depends on the tyre.

## Why
A friction typed into a test would be a copy that drifts from skelly's; reading it from the verified cache keeps one source. One car for every drive scenario means a fixture change shows in all of them at once.

## Consequences
The sources' tests need the verified vehicle cache; CI runs them as their own step.
