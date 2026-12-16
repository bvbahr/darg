---
date: 2026-12-16
read_if:
  - you change the boundary check, sim-symbols or the forbidden list
  - the symbol check passes on one host and fails on a smaller CI runner
refs:
  - mise-tasks/boundary
  - mise-tasks/sim-symbols
  - mise-tasks/sim-symbols#link
  - toolchain/sim-boundary.json
---

# L-CYPAOLSEX5DWXX3O A scan of C3 source cannot hold the simulation's boundary alone, and the compiled simulation's debug sections made the symbol check fail on a 2-CPU host only

## Observation
C3 lets code reach a clock or a file with no import or through an alias: an unqualified `@builtin` such as `rand` seeds from the clock, a `module` alias renames a path, a `::` chain reached through `import std::math` makes `uuid::generate_v7` callable, and `$$sysclock` reads a clock outright. A scan of source is exact only with an allowlist, a rule for every compiled suffix and for where a module may be declared, so it refuses the routes it names. The simulation compiled alone shows the ordinary functions it reaches, so the two checks together hold the boundary against our own accidents.

Confirmed: the debug sections matter. `environ`, named only in the DWARF of discarded code, failed the link on GitHub's 2-core runner and not on a 16-core host, and a docker run limited to 2 CPUs reproduced it. Dropping the debug sections before linking fixed it. Why a 2-CPU host differs from a 16-CPU one is unknown; it is not module splitting, as c3c 0.8.7 builds a static library as one module.

A precaution, not shown to matter: the thread count of the compile is fixed too, in case it is a factor.

## Why it matters
A boundary check that passes on a big host and fails on the runner, or that a macro expanded elsewhere slips past, looks like a held boundary and is not. A macro that only callers outside src/sim expand is invisible to both checks.
