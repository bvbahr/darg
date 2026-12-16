---
date: 2026-12-16
read_if:
  - you wrap a cross-module call in a local fn of the same name
refs:
  - src/loader/content_files.pmr
---

# L-QAYFEOOTEFYG5F43 A local fn named like a method is picked by UFCS and recurses

## Observation
`source.read(...)` inside a local `read` called the local fn again, and four tests failed. Qualified, `tuning_source::read(source, ...)` calls the module's.

## Why it matters
Qualify cross-module calls whose name a local fn shares.
