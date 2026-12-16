---
created: 2026-12-16
---

# B-7GZICWBD46TS6556 A hook test that the pre-commit snapshot carries the Box3D submodule at its gitlink revision

## Why
The pin check inside the hook reads the gitlink from `DARG_BOX3D_GITLINK` and the hook unpacks the submodule into the checked copy; pins-test shows the check's side only, so a hook that stops unpacking the revision would pass until the sources it should hold are missing. Pomar's tools/test-hooks holds the same thing on its line.

## Done-when
- A test commits in a real repository with the submodule and shows the hook's copy carries the sources at the gitlink revision, and that a wrong revision there is refused.

## Notes
TODO
