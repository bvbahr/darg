---
date: 2026-12-16
read_if:
  - you write pomar code in darg
  - you write the evaluation of pomar
refs:
  - src/main.pmr
  - src/content/tuning_test.pmr
---

# L-XQDDHPBCQB47IGTU pomar friction in S1: a fast loop whose costs are cross-module structs, allocator forms, ownership and --deny-warnings

## Observation
- The loop is fast at S1's first 709 lines: pomar check 10 ms, fmt --check under 10 ms, 37 tests in 0.13 s, a debug build in 0.12 s, a release build in 1.6 s. Errors mostly name the fix.
- Costs met once each:
  - a plain data struct needs every field pub to be built or read across modules;
  - a function returning a type of its own module is declared on the type, test helpers included;
  - there is no struct update syntax, so a test helper with default parameters stands in;
  - allocator forms differ: mut allocator for a *mut parameter, &mut allocator for a local Allocator, and mut arena.allocator() cannot be a temporary; a test needing an arena must itself be #alloc fn;
  - --deny-warnings fails one- and two-letter names, a bare bool argument, and a let mut that settles early;
  - an early return from a loop holding own values is refused, which forced main into play (opens and closes) and run (borrows);
  - consuming every own field of an own struct consumes it, so a later forget is 'use of consumed path';
  - an untyped float array literal is f64, and an untyped array literal is a growable Array, not a fixed array; an error set is written `pub error A = B | C`.
- Helps: a _test file's pub helpers reach the tests of every module importing the tested module, so one fixture serves several modules' tests; an own struct is checked closed on every path.

## Why it matters
Evidence for the evaluation's friction dimension, pomar alone. The costs are naming, layout and ownership rules learned once, not runtime surprises.
