---
status: accepted
date: 2026-12-16
read_if:
  - you call an SDL3 function or change how SDL3 is installed
refs:
  - pomarlang:vendor/sdl3.pmr
---

# D-GLYVNFVVMUSZ3XRD SDL3: the packaged 3.2 line, built from source at 3.4 only when darg needs a 3.4 function

## Context
pomar v0.1.0's SDL3 binding is generated from SDL 3.4.2 headers; 29 of its functions are missing from SDL 3.2.10, Debian's package, which the renderer spike proved (U-N7KCLZ2K4L2NWWTC). A call to one passes `pomar check` and fails only at link.

## Decision
darg runs on the packaged SDL3 3.2 line and calls only functions present since 3.2.0. When darg needs a function only SDL 3.4 has, SDL 3.4 is built from a pinned source tag instead (owner, 2026-12-16).

## Why
The package is what the spike proved and what a player's distro ships; a source build is worth its cost only when a needed function demands it.

## Consequences
- Adding a call to one of the 29 is the trigger for the source build, made as a change of its own with the pin and configure flags in the repo.
- CI's link of the graphical program is what catches a call the pinned SDL3 lacks.
