---
created: 2026-12-16
---

# B-7GZICWBD46TS6556 A hook test that the pre-commit snapshot carries the Box3D submodule at its gitlink revision

## Why
`mise-tasks/pins-test` covers the pin check's own refusals but nothing covers the pre-commit hook handing the check the pinned Box3D sources, so a hook that stopped doing so would go unseen until a commit failed for the wrong reason. Cues: `.githooks/pre-commit`, `mise-tasks/pins-test`; pomar's tools/test-hooks holds the same on its line.

## Done-when
- A test commits in a real repository with the submodule and shows the hook's copy carries the sources at the gitlink revision, and that a wrong revision there is refused.

## Notes
TODO
