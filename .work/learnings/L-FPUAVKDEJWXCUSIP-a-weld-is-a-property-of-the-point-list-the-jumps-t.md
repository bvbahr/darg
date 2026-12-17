---
date: 2026-12-17
read_if:
  - you weld a seam or measure a crossing
refs:
  - src/sim/crossings.pmr
---

# L-FPUAVKDEJWXCUSIP A weld is a property of the point list: the jumps' toes measure 0.01 to 0.14 mm once paved, with Box3D untouched

## Observation
Paved as one mesh, the three toes that strayed 27.0, 27.0 and 54.5 mm in the seam (and 44.3 mm in the launch) measure 0.011 to 0.021 mm at the shipped rate and 0.142 mm at worst at the control rate, launch and flight 0.0; the table's flight entry fell from 100 to 258 mm to 0.004 mm. The mesh is built in pomar from shared vertices, so the weld is measured in pure pomar; Box3D only needs triangles that share vertices, and drops collapsed ones silently (L-F23N7I6A7J23ZLT3). Performance: three more meshes, not measured apart.

## Why it matters
A seam is removed by the points, not by the binding: the FFI and Box3D stay as they are.
