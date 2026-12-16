---
date: 2026-12-16
read_if:
  - you move a line's tasks or tools to mise
  - you write the evaluation of pomar
refs:
  - mise.toml
  - tools/darg-env
  - .githooks/lib#run_checks
---

# L-BZG5UDN7Z36VZ4EC The move to mise on the five dimensions: the lock, the hook snapshots and the shadowed python are where it bites

## Observation
- Toolchain: mise took over the pomar fetch with the same checksum the old pin held, and replaced the hand-rolled unpack and version check and the licence linter's virtualenv. The linter needs an encoding module that nothing ships with it, which only the CI image lacked.
- Development friction: mise trusts a copy of a commit only when told to, so each hook snapshot has to resolve its own tools; a pinned python shadows the system's, so a helper needing a distro package must name the system python; tasks must find their checkout from their own file, not the working directory; the lock pins nothing unless an install is made to enforce it.
- FFI: none touched.
- Correctness: the same tests and checks pass; the hooks' tests gained the before-mise case, a pin-bump push and a cleanup check, and the build folder has a test of its own.
- Performance: the checks still take about 50 s; mise's start costs a few ms a task.
- Separation of pomar from Box3D: pomar comes from mise, Box3D stays a submodule built by the box3d task, each pinned its own way.

## Why it matters
Each fix here came from a review finding a place where the checkout's tools, not the commit's, were what ran. Extends L-CGUCS3W43FKCOZMN.
