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
- Toolchain: mise's github backend takes the linux-x64 pomar asset by itself, and its lock checksum is the old pin's sha256, so mise.lock replaced pomar.pin and the hand-rolled fetch, unpack and version check; the pipx lock under .mise/locks replaced toolchain/reuse.lock and python3-venv. reuse needs an encoding module, none ships with it: its charset-normalizer extra, locked, replaces an apt package.
- Development friction: a hook cannot use mise in a copy unless the copy is trusted, so each snapshot trusts itself for one run and installs its own pins; a pinned python shadows the system python3, so a helper that needs a distro package (Pillow) names /usr/bin/python3; tasks find their checkout from their own file, not the working directory; the lock is enforced only by `mise install --locked`.
- FFI: none touched.
- Correctness: the same 867 and 92 tests and the same checks; test-hooks gained the before-mise case (the real scripts of the last commit before the move), a pin-bump push and a scratch-cleanup check; test-env covers the build folder.
- Performance: the checks still take about 50 s; mise's start costs a few ms a task.
- Separation of pomar from Box3D: pomar comes from mise, Box3D stays a submodule built by the box3d task, each pinned its own way.

## Why it matters
Each fix here came from a review finding a place where the checkout's tools, not the commit's, were what ran. Extends L-CGUCS3W43FKCOZMN.
