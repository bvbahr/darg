---
date: 2026-12-16
read_if:
  - you guard a native library's numeric overflow from pomar
refs:
  - physics/box3d.pmr#body_takes_mass
---

# L-BGCBYZ5BKXKDSMUQ Bounding a C library's arithmetic by invariants does not converge in review; replaying it step for step does

## Observation
Making every Box3D shape leave its body with finite mass took eight review rounds. Each round bounded one property (size, density, the hull's measures, the density products, the summed inertia, the determinant), and each time the reviewer found an intermediate Box3D forms that the property did not cover: shifted inertias added across shapes, the cross products inside the inverse, the centre and velocity moved on attach. Attaching and then undoing did not work either, because Box3D had already changed the body. What converged was predicting the result before attaching, by repeating the library's own operations in its order and precision and requiring every intermediate finite.

## Why it matters
For the next native call whose arithmetic can overflow, start from a step-for-step replay of the library's code with line citations. Undo after the call is not safe when the library changes state it never restores.
