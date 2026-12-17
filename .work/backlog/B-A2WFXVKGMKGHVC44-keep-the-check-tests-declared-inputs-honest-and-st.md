---
created: 2026-12-17
---

# B-A2WFXVKGMKGHVC44 Keep the check tests' declared inputs honest, and stop steps inheriting the snapshot flag

## Why
A step is skipped by the inputs `toolchain/checks.json` declares for it (D-I5EIYVYX2Q25OC55). When a test of the checks comes to read a path nobody declared for it, the hook can skip that test wrongly, and only CI says so. Separately, every step inherits `DARG_CHECK_SNAPSHOT`, so a step that one day runs a nested check in another tree would cache there.

## Done-when
- Something other than CI flags a check step that reads an undeclared path, for example a test that runs each step in a tree holding only its declared inputs.
- The driver removes `DARG_CHECK_SNAPSHOT` from the steps' environment.
- `mise-tasks/check-test`'s docstring names all its sections, the hook's integration test included.

## Notes
Both review findings were low in round 3 of the faster-precommit task (U-ZEKIULMD2EQ2QL3Y).
