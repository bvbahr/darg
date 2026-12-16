---
date: 2026-12-16
read_if:
  - joining meshes or solids whose corners are nearly coincident
  - tempted to widen or narrow a weld tolerance to close a seam
refs:
  - src/paving.goose#ridge
  - src/paving.goose#closed
---

# L-45DFOMYVEHET7H7S Welding near-coincident geometry by tolerance kept failing review; construction plus a closure check held

## Observation
- Joining a ramp into a region by finding the vertices within the weld distance (0.1 mm) of its toe failed five review rounds running: slabs a hair apart that welded at one end and not the other, a bottom vertex 0.127 mm off the chord, a line contact that put four triangles on an edge, outline points 0.08 mm apart that merged. Each fix narrowed one tolerance case and the next review found another.
- What held: derive the seam from the removed walls' own edges (chain by vertex identity), refuse every contact and outline the construction does not cover, and check every built region for closure at load, so an unforeseen case is a named refusal.

## Why it matters
A tolerance decides which of two near points are one, and any two decisions a tolerance makes independently can disagree. Make the accepted set small enough to be sound by construction and verify the result, instead of closing the gap case by case.
