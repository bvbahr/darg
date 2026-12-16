---
date: 2026-12-16
read_if:
  - you rebuild or merge a parsed JSON value in pomar
  - you write the evaluation of pomar
refs:
  - src/content/override.pmr#repeated_keys
  - src/content/reader.pmr
---

# L-GVZTZO6EZ27P75LM Correctness: std/json keeps repeated keys, and json::put drops one silently

## Observation
Correctness, on the five dimensions: pomar's std/json keeps duplicate keys (`Value.Obj` holds parallel `keys` and `vals`), so "a key given twice" is detectable on a parsed value by walking `json::members`; `json::get` reads the last and `json::put` replaces. The first review of the merge found that building results with `json::put` dropped a base repeat silently; the tests had not caught it because they only fed repeats in the override.

## Why it matters
Any code that rebuilds a parsed document in pomar must check for repeats before `json::put`, or it removes evidence a later check relies on. Tests for repeat handling need repeats in every input, not only the one being validated.
