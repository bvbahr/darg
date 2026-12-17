---
date: 2026-12-16
read_if:
  - you bind a C callback in pomar
  - you add a test that imports the Box3D binding
refs:
  - physics/box3d.pmr
  - physics/box3d_test.pmr
  - tools/check-imports.py#check_physics
---

# L-7PLFZZXXJPJN5KR3 pomar v0.1.0 passes a plain fn as a C callback, and a binding test needs its own module

## Observation
pomar v0.1.0 hands a plain function to C as a callback with no adapter: it widens to an optional unsafe function pointer, and a global the callback writes must be an unsafe mutable binding. A test that imports the Box3D binding and brings C or externs of its own has to live in a module of its own, since pomar loads a test sibling into every test build that reaches the binding. A test that needs only the binding's private names (the mass read-back, physics/box3d_test.pmr) is its test sibling instead, which tools/check-imports.py admits on narrow rules: a reviewed import only, no foreign declaration, library or C source of its own, no symbolic link. That keeps the binding's public API from growing a name for a test (D-PQ5SAHZVM73KPKU7).

## Why it matters
It saves writing C shims for Box3D's callbacks (the friction mix, the log function) and explains where binding tests go. It stops being true with a pomar release that changes callback types or test module visibility.
