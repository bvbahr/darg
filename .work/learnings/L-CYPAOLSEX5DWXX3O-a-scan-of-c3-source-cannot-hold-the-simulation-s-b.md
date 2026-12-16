---
date: 2026-12-16
read_if:
  - you change the boundary check, sim-symbols or the forbidden list
  - the symbol check passes on one host and fails on a smaller CI runner
refs:
  - mise-tasks/boundary
  - mise-tasks/sim-symbols
  - toolchain/sim-boundary.json
---

# L-CYPAOLSEX5DWXX3O A scan of C3 source cannot hold the simulation's boundary alone, and the compiled simulation's debug sections and thread count decide whether the symbol check agrees across hosts

## Observation
C3 lets code reach a clock or a file with no import or through an alias: an unqualified `@builtin` such as `rand` seeds from the clock, a `module` alias renames a path, a `::` chain reached through `import std::math` makes `uuid::generate_v7` callable, and `$$sysclock` reads a clock outright. A scan of source is exact only with an allowlist, a rule for every compiled suffix and for where a module may be declared, so it refuses the routes it names. The simulation compiled alone shows the ordinary functions it reaches, so the two checks together hold the boundary against our own accidents.

The debug sections matter: `environ`, named only in the DWARF of discarded code, failed GitHub's 2-core runner and not a 16-core host, so they are dropped before linking and the thread count is fixed. The cause of the difference between hosts is unknown; it is not module splitting, as c3c 0.8.7 builds a static library as one module.

## Why it matters
A boundary check that passes on a big host and fails on the runner, or that a macro expanded elsewhere slips past, looks like a held boundary and is not. A macro that only callers outside src/sim expand is invisible to both checks.
