---
date: 2026-12-16
read_if:
  - you bind a C callback in pomar
  - you add a test that imports the Box3D binding
refs:
  - physics/box3d.pmr
---

# L-7PLFZZXXJPJN5KR3 pomar v0.1.0 passes a plain fn as a C callback, and a binding test needs its own module

## Observation
pomar v0.1.0 hands a plain function to C as a callback with no adapter: it widens to an optional unsafe function pointer, and a global the callback writes must be an unsafe mutable binding. A test that imports the Box3D binding has to live in its own module named after the binding, since a sibling test module of another name cannot see it.

## Why it matters
It saves writing C shims for Box3D's callbacks (the friction mix, the log function) and explains where binding tests go. It stops being true with a pomar release that changes callback types or test module visibility.
