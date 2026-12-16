---
date: 2026-12-16
read_if:
  - you link a C library or its test-only C from pomar
  - you write the evaluation of pomar
refs:
  - physics/box3d.pmr#library
  - physics/binding_test.pmr#probe
---

# L-D7P4YRP35IE64ZGI pomar's toolchain for a C library in the binding slice: #library takes an archive path, #c_source compiles test-only C, and every pomar command runs from the repo top

## Observation
- `#library` took a path to a static archive, relative to where pomar runs, and `#c_source(..., include = ...)` compiled test-only C inside a `_test` file. Box3D needed no pomar-side build support and no adapter.
- The price is that every pomar command runs from the repo top, where the archive path resolves; the library's own build stays outside pomar, in a script.

## Why it matters
Evidence for the evaluation's toolchain dimension, pomar's side only: a C library costs a path and a script, not a build-system integration. Extends L-MK3XTYAHGZTC5FPV and L-76IBTBK4DWDLS3M5.
