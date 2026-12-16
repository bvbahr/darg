---
status: accepted
date: 2026-12-16
read_if:
  - you change the grid, its shader or its look
  - you draw a procedural pattern on surfaces
refs:
  - src/render.goose#FRAGMENT_SHADER
  - src/render_check.goose#flat_grid_matches
  - src/look.goose#Grid
---

# D-QA3UJYZJ32ROJGN7 The grid is box-filtered analytically, its lines a width on the surface

## Context
The 1 m grid, drawn as lines a pixel wide at any distance, beat into moire on far ground and on faces seen edge on, and flickered on faces lying in a grid plane. The shaders are GLSL 450 through `embed_shader`, so screen-space derivatives are at hand.

## Decision
The grid is box-filtered analytically over each pixel's footprint, the length of the derivatives of each axis's coordinate, in linear light. Its lines have a width on the surface (`grid.line_width` in `content/look.json`); each axis's train of lines is integrated whole in closed form, a line under a footprint wide is drawn a footprint wide and as much fainter, and the share eases to the cell's mean as cells come under two pixels. A face lying in a grid plane takes none of that plane's lines. `src/render_check.goose` holds the shader pixel by pixel and the far ground's mean.

## Why
A distance fade alone leaves faces seen edge on near the camera shimmering. A line a pixel wide covers more of its cell the farther it is, so no distance has one right mean to fade to; a width on the surface keeps each cell's mean colour the same at any distance and angle. Integrating only the nearest line loses its neighbours' share once a line and the footprint together pass a cell. A face in a grid plane would otherwise be all line or none by the rounding of its depth.

## Consequences
Near lines are about two pixels wide at the chase camera's distance and fainter than the old ones from some 10 m on; far ground shows one colour per material, so a frame has fewer colours. The look gains a required key, `grid.line_width`, under `grid.spacing`.
