---
date: 2026-12-17
read_if:
  - you run a mutation or a single test by name filter
refs:
  - src/sim/brake_fixture.pmr
---

# L-EQWLULKPFLWPO6E2 A test-name filter selects matching tests in every file

## Observation
A filter such as `full_pedal` or `patch` runs every test whose name contains it, in every file. In w-brake-4x4, a `patch` filter also ran the box car's patch test, and another mutation failed a test from T1.

## Why it matters
A mutation run filtered by name can fail, or pass, on tests outside the ones it targets. Before you read its log as evidence, check which tests it actually ran.
