---
status: accepted
date: 2026-12-16
read_if:
  - you port a part of the Goose line to C3
refs:
  - README.md
---

# D-QMUDI4KZELTBSTTF The Goose code leaves the c3 branch; the port reads it on main

## Context
The c3 branch forked with the Goose line's code: its source, the Goose submodule and toolchain, its mise tasks and its workflows (owner, C3 kickoff sheet, question goose-source).

## Decision
The Goose code leaves the c3 branch at once; the C3 port reads it on main.

## Why
A clean branch from the start: no second, unmaintained build, and nothing Goose-specific for a check, a hook or CI to trip over.

## Consequences
- Porting a part means reading it on main, at the commit the C3 unit names.
