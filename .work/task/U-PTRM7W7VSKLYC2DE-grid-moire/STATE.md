---
phase: finalize
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - The far ground and grazing side faces show no moire in the S3 screenshot views
---

# task/grid-moire

## Purpose
The 1 m grid shimmers into moire on far ground and on faces seen edge on, which hides the ground it is there to help judge; filtering it keeps it crisp near the camera and calm far off.

## Scope
In: the grid's fragment shader in `src/render.goose`, the grid's line width as content (`content/look.json`, `src/look.goose`).
Out: multisampling, mipmapped textures, the rest of the renderer; S4's overlay.

## Context & constraints
The grid is filtered in linear light, as D-EP52ZWMXUKWJNOT6 lights and blends everything. The shaders are GLSL 450 through `embed_shader`, so screen-space derivatives (`dFdx`, `dFdy`, `fwidth`) are available.

### Origin
Promoted from backlog: B-T6UQJIUDAYQWMYOY Fade or mip the 1 m grid where it shimmers into moire

### Why
S1's 1 m grid shimmers into moire on far surfaces and on side faces seen edge-on (walls, kickers, the causeway), which distracts from judging the ground (S3's screenshots).

### Done-when
- The far ground and grazing side faces show no moire in the S3 screenshot views

### Notes
The grid is box-filtered analytically from the screen-space derivatives rather than faded by distance, as a distance fade leaves faces seen edge on near the camera shimmering. Lines get a width on the surface (`grid.line_width`), as a line a pixel wide at any distance covers more of its cell the farther it is, so no distance has one right mean to fade to. The footprint integrates the whole periodic train of lines in closed form, as integrating only the nearest line loses its neighbours' share once a line and the footprint together pass a cell, which shifts the mean the fade then eases to. The old moire on the course slab's front face came from that face lying in a grid plane (z constant on a whole metre), where the line test divided rounding noise by rounding noise.

## Next
Harvested and in finalize: close the task; the owner's judgement of the grid in S4's chase view is B-4F2B7H3NTP5Y2XAJ.

## Evidence
- Start view, 1280x720 on lavapipe, before and after, with 2x crops of the far ground, the slab's front face, the kickers and the near grid: `/scratch/agent2/darg/U-PTRM7W7VSKLYC2DE/shots/{before,after}/`; the showroom's near grid in `after/showroom.png`.
- Moire as the spread of 16x16 pixel block means, in linear light, over plain ground in the start view (rows 480 to 672, columns 0 to 384): 4.3 % of the mean before, 0.11 % after. High-frequency energy (mean absolute Laplacian, 0 to 255): slab face 45.5 to 7.2, kickers 23.5 to 5.8, near ground 18.4 to 1.5.
- `render-check` holds it: far gridded ground averages its cells' mean (off 0.04 %) with its squares straying 0.2 %, against 1 % tolerances; the pre-change shader strays 28 % and a point-sampled grid 1.7 %, and both fail.
- `render-check` also holds the shader pixel by pixel, on ground seen from above and a wall in a grid plane without perspective, against the lines' share counted at 4096 points a pixel: off by at most 0.0031 of the linear range against a 0.006 tolerance, at footprints from 0.02 to 0.7 cells. Mutations each fail it: only the nearest line integrated (the neighbour cases, by 0.028 and 0.011), a flat shader of the cells' mean (every case, while it passes the far check), no fade (the fade case), and lines of full width on faces in a grid plane (the wall, by 0.48).
- `mise run check`, `mise run test` and `mise run render-smoke` pass.

## Harvest
- [x] decision: the grid is box-filtered analytically from screen-space derivatives, its lines a width on the surface, drawn at least a pixel wide and as much fainter, easing to the cell's mean colour under two pixels a cell; a face lying in a grid plane takes none of its lines → D-QA3UJYZJ32ROJGN7 (local)
- [x] learning: a procedural pattern on flat-shaded hulls meets faces lying exactly in its planes (course elements sit on whole metres), where a derivative-based test divides rounding noise by rounding noise; a test over such faces needs a defined answer, not a guard → L-7VSUWN3PNTPOVQBU
- [x] backlog: judge the grid's line width and colour in the S4 chase view → B-4F2B7H3NTP5Y2XAJ

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 grid filtered analytically, line width as content, render-check holds the far grid's mean
- 2026-12-16 review (FIX): the filter integrates the whole train of lines; render-check holds it pixel by pixel, near and on a wall in a grid plane
- 2026-12-16 re-review APPROVED; the footprint's ends are taken within the cell; harvested into D-QA3UJYZJ32ROJGN7, L-7VSUWN3PNTPOVQBU, B-4F2B7H3NTP5Y2XAJ
- 2026-12-16 phase execute → finalize
