---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you change the GLB reader or the exporter's output
  - a model reads in the showroom but draws wrongly
refs:
  - src/model/glb.c3#load
  - src/tests/glb_tests.c3
---

# D-N3DAV45L2BLVZ7VT The GLB reader refuses everything outside the exporter's subset and hands over a model whole

## Context
The Goose line's GLB subset reader was the reference. The pinned pack's exporter writes one narrow shape of file, and a reader that accepts more would turn an exporter change into a silent misdrawing.

## Decision
The reader accepts only the exporter's subset and refuses every other file by name, going beyond Goose's subset where pomar's review found a way to misread; the rules and their refusals are `glb::load` and `src/tests/glb_tests.c3`. A read hands over a model whole or nothing.

## Why
Each refusal is a way a GLB can read without error and draw wrongly. The atomic hand-over keeps a refused file from leaving a model that a caller might use.

## Consequences
An exporter change outside the subset stops the import at the file, naming the rule, rather than reaching the screen.
