---
date: 2026-12-16
read_if:
  - comparing the lines' toolchains or CI setup for the language evaluation
  - weighing what a check or test run needs installed on a host
refs:
---

# L-6LCK7XGZGTJRWDGQ goose check fetches packages without building their C

## Observation
On the Goose line, `goose check` fetched a package but did not build its C, so the checks and headless tests needed no system packages; only building gfx needed SDL's development packages.

## Why it matters
It is evidence for the toolchain comparison, not setup guidance for this line: the Goose line could run its checks and tests on a bare CI runner and on a host without SDL's packages. Whether the C3 line can do the same depends on how it builds Box3D and SDL3, and is measured on this line.
