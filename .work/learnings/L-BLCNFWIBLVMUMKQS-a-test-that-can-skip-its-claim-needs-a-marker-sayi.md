---
date: 2026-12-17
read_if:
  - writing a test that measures or skips
  - a runner must tell a judged test from a recorded one
refs:
  - mise-tasks/test-timing
  - src/assets/step_rate_test.pmr
---

# L-BLCNFWIBLVMUMKQS A test that can skip its claim needs a marker saying what it did

## Observation
A test that returns early when it is not asked to judge, or that records a figure without asserting it, passes exactly like one that held its claim. test-timing tells them apart by markers. Each judge prints its marker only after its assertions hold, and each record-only test prints a different one once it has run. Review found an early version that printed the judge's marker before its assertions. It also found one that pinned a record-only outcome, so a valid measurement would have failed CI.

## Why it matters
A pass that may have asserted nothing is no evidence. Where a test can skip its claim, the runner should require a marker that prints only after what it vouches for. A measurement and an assertion get separate markers, and the runner requires the kind each test owes, not the outcome a record happened to have.
