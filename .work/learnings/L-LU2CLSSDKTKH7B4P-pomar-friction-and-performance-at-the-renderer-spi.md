---
date: 2026-12-16
read_if:
  - you measure performance or write the evaluation of pomar
refs:
  - spike/sdl3-gl/spike.sh
---

# L-LU2CLSSDKTKH7B4P pomar friction and performance at the renderer spike: no image writer in std, fmt's column realignment, frame time is the driver's

## Observation
- pomar's std has no image writer (a PNG writer exists only among its examples), so the spike wrote frames as PPM and converted them outside pomar.
- `pomar fmt` realigns the `=` column of neighbouring `let`s on every edit, so small edits produce wide diffs; `fmt --check` in the hooks keeps it honest.
- At the spike's size, frame time is the renderer's, not pomar's: 0.25 to 0.55 ms a frame on Mesa llvmpipe under Xvfb, where vsync does not throttle. pomar's share was not measurable.
- SDL3 turns SIGINT into its quit event, so a loop that handles quit also ends cleanly on Ctrl-C; a key press could not be injected under Xvfb, so Escape was untested.

## Why it matters
Evidence for the evaluation's friction and performance dimensions. Performance has to be measured on darg's real workload (physics stepping, many bodies), since a small draw says nothing about the language.
