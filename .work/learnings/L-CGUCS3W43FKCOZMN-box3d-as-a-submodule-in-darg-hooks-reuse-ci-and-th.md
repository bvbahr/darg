---
date: 2026-12-16
read_if:
  - you change how Box3D is fetched or built
  - you change the hooks, mise-tasks/check or CI for a submodule
refs:
  - mise-tasks/box3d#ensure_pinned_source
  - .githooks/lib#add_submodules
  - mise-tasks/test-hooks
---

# L-CGUCS3W43FKCOZMN Box3D as a submodule in darg: hooks, REUSE, CI and the build each need the pinned sources, as pinned

## Observation
- Plain `reuse lint` does not read a submodule, so the licence check needs `--include-submodules`; a blanket licence over a submodule mislicensed its bundled third-party files, which each need their own.
- CMake caches the absolute source directory, so a build directory shared by checkouts breaks or mixes products; the directory is named by checkout, and DARG_BUILD is made absolute so a link to the archive cannot dangle.
- A populated submodule at another revision, or with edited files, builds silently; the script compares HEAD with the gitlink and refuses modified tracked files.
- A hook's snapshot of a commit holds no submodule, so each snapshot is given the checkout's submodule at the revision that commit's gitlink names, not the checkout's HEAD; mise run test-hooks proves it with a two-revision toy submodule.
- The CI container has no git, so a submodule checkout needs git installed before it; the archive download has none.

## Why it matters
Each is a way a local proof or a check ends up about different sources than the pinned ones. Extends L-PRAXW2ORLT2LCECF.
