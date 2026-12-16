---
date: 2026-12-16
read_if:
  - you import code from outside src
  - you add a project folder beside src
refs:
  - physics/box3d.pmr
  - tools/check-imports.py#normal_form
---

# L-MCLN7AMB3PZQVLKS pomar lets a relative import leave the project folder, and fmt and check of src do not follow it

## Observation
pomar v0.1.0 lets a relative import leave the project folder (../../physics/box3d works), so a module outside src can be reached. pomar fmt and pomar check of src neither format nor check it, so physics/ is a project of its own with its own test and format runs.

## Why it matters
A guard written for src does not see what src imports from outside it, which is why the import check treats the physics path as its own listed case. It stops holding if pomar scopes check or fmt by import closure.
