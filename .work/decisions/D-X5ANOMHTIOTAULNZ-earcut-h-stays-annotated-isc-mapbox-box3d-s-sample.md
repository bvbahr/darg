---
status: accepted
date: 2026-12-16
read_if:
  - you change REUSE.toml or bump the Box3D submodule
  - a vendored file carries no licence notice
refs:
  - REUSE.toml
---

# D-X5ANOMHTIOTAULNZ earcut.h stays annotated ISC (Mapbox); Box3D's samples stay in REUSE coverage

## Context
earcut.h in Box3D's samples carries no licence notice. The owner first chose to leave the samples out of REUSE coverage, but reuse 6.3.0 cannot leave a path inside an included submodule out of lint: REUSE.toml has no exclude key, the superproject's git ignores are not read inside a submodule, and lint has no ignore option.

## Decision
earcut.h stays annotated ISC, copyright Mapbox, in REUSE.toml, and Box3D's samples stay inside REUSE coverage. The owner chose this on drive-calls/pomar-reuse-samples, 2026-12-16.

## Why
The file matches Mapbox's upstream earcut.hpp, which is ISC. One annotation keeps every entry true to a notice or a source. The alternatives each cost more: a sparse checkout needs clone-local setup on every clone and in CI; a blanket LicenseRef would replace the real licences of the other sample files; linting a file list loses lint's project-wide checks.

## Consequences
- A Box3D bump that changes samples/ is checked against the per-file annotations like the rest of the submodule.
