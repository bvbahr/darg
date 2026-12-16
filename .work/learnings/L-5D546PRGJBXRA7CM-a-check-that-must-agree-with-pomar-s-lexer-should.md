---
date: 2026-12-16
read_if:
  - you write a check that reads pomar source
  - you change the import check (tools/check-imports.py)
refs:
  - tools/check-imports.py#backstop
---

# L-5D546PRGJBXRA7CM A check that must agree with pomar's lexer should take the compiler's emitted C as its backstop, not copy the lexer

## Observation
A hand-copied lexer drifts from the compiler's: six review rounds of the import check each found one more case (a raw string's first newline, a bare CR, a malformed \x escape, comments inside directives). A check that must agree with the compiler agreed only once it took the compiler's own account of the program, its emitted C and #line files, as a backstop.

## Why it matters
Another check that reads pomar source for a safety property will be tempted to copy the lexer. It should read what the compiler produced and keep the lexical pass as a fast message, so its agreement does not depend on every rule being copied right.
