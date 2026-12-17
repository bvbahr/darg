---
date: 2026-12-17
read_if:
  - you want a table of functions or callbacks in Goose
  - you are adding a test module
refs:
  - src/tests/harness.goose#module
  - src/tests.goose#modules
---

# L-7XEDQ6FGVK2LC553 Goose cannot store function values

## Observation
Goose has no function values to keep in a list or struct, and no explicit type arguments for a generic function parameter. A table of named functions is written as a sequence of calls, each passing its function as a generic argument.

## Why it matters
The test modules are listed once, in a function the runner calls twice: first to learn the names, then to run them. A second list of names would let a new module escape the full run. Revisit this if Goose gains function values.
