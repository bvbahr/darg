---
date: 2026-12-16
read_if:
  - a test needs a loader of the module under test
refs:
  - src/loader/override_fixture.pmr
---

# L-JJS2GLPFMMLFAC54 A test file shares its module's imports, so it cannot import a module that imports it

## Observation
tuning_source_test importing course_files made an import cycle. A fixture that reads nothing of the loader (override_fixture) and tests moved to the module that already imports both fixed it.

## Why it matters
Put such a test in the module above, or give the shared helper a module of its own.
