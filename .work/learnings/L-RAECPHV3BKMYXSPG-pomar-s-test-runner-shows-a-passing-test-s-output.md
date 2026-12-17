---
date: 2026-12-17
read_if:
  - reading a test's println output
  - running one test with mise run test -- --run
refs:
  - mise.toml
---

# L-RAECPHV3BKMYXSPG pomar's test runner shows a passing test's output only under -v

## Observation
A passing test's println is shown only with -v, and `mise run test -- --run` selects tests by a substring of their name, not by a pattern.

## Why it matters
A measurement printed by a passing test is otherwise invisible, and a selector written as a pattern quietly runs nothing. It stops being true with a change to pomar's runner.
