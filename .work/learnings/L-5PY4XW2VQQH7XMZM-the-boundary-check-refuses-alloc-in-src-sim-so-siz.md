---
date: 2026-12-16
read_if:
  - the boundary check refuses an allocation in src/sim
  - you return a result from a pool in the simulation
refs:
  - mise-tasks/boundary
  - src/sim/vehicle/vehicle.c3
---

# L-5PY4XW2VQQH7XMZM The boundary check refuses alloc:: in src/sim, so sized results are Lists

## Observation
The boundary check audits modules by call site, so allocation through `std::core::mem::alloc` is refused in `src/sim` while `std::collections::list` is allowed. A sized result in the simulation is therefore a list, and how one outlives a pool is shown by `vehicle::read` in `src/sim/vehicle/vehicle.c3`.

## Why it matters
The first thing a simulation-side change reaches for, a sized array, is refused by the check, and the fix is in the container, not an exemption.
