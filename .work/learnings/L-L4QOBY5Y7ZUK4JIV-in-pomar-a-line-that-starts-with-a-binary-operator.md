---
date: 2026-12-16
read_if:
  - you break a long expression across lines in pomar
  - you write the evaluation of pomar
refs:
  - pomarlang:doc/spec/grammar.md
---

# L-L4QOBY5Y7ZUK4JIV In pomar, a line that starts with a binary operator silently starts a new statement

## Observation
In pomar v0.1.0 a line that starts with a binary operator begins a new statement. A `let` whose expression continues on the next line with `- 1` compiles with no warning, even under `--deny-warnings`, and the `- 1` is silently dropped. A continuation line starting with `*` is read as a dereference and is caught only when the type is not a pointer. It was the one silent-miscompile class the renderer spike found.

## Why it matters
It is a correctness hazard no check in darg's hooks catches, so long expressions in darg break after the operator, never before it. It also counts against pomar in the evaluation's correctness dimension, and is worth reporting upstream.
