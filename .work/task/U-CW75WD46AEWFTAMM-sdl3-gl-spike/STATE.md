---
phase: finalize
parent: U-ICF7XXGQ3VCBUY5G
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A C3 program built with c3c 0.8.7 (through mise) and the c3lang/vendor sdl3 and opengl bindings at bd2c686 opens an SDL3 window with a GL context and draws a lit, depth-tested, rotating 3D box with a perspective camera, against this host's SDL 3.2.10
  - 'Evidence on this host: screenshots and a short clip captured under Xvfb with Mesa, plus the exact build and run commands, linked for the owner through dert'
  - 'Every fix the vendored bindings needed (version gap: they declare SDL 3.5.0 and name C3 0.8.1) is listed, and findings on the five evaluation dimensions are in Harvest, separating C3 from SDL3, GL, Mesa and the bindings'
---

# task/sdl3-gl-spike

## Purpose
Show that C3's vendor SDL3 and OpenGL bindings compile, link and draw a lit, depth-tested 3D scene with c3c 0.8.7 on this host, before anything is built on them (D-YD3AIBGP4RRUNQEF). Diagnostic: findings and evidence are kept; the spike code lives in scratch and is not the renderer.

## Scope
In: a throwaway C3 program in scratch (`/scratch/agent1/darg/U-CW75WD46AEWFTAMM/`) with an SDL3 window, a GL 3.3+ core context, a lit and depth-tested rotating box under a perspective camera, run headless under Xvfb and Mesa; every binding fix listed; findings in Harvest.
Out: any spike code in the repo; the renderer's design; mise.toml and CI changes; raylib.

## Context & constraints
Bindings are copies of c3lang/vendor `sdl3.c3l` and `opengl.c3l` at bd2c686, never fetched by c3c's vendor-fetch. They declare SDL 3.5.0 and name C3 0.8.1; this host has SDL 3.2.10 (libsdl3-dev) and Mesa 25.0.7. c3c 0.8.7 came through `mise x github:c3lang/c3c@0.8.7 -- c3c` without touching the repo's mise.toml (D-73CFM6YJXEGNM6FO).

## Next
Finalize: harvest the items below, then close.

## Evidence
All on this host, run 2026-12-16. Full write-up, images, clip and source: http://10.11.1.21:8765/_/s/77frbsk52k (darg's dert shelf, `c3-sdl3-gl-spike`).

- Compiler: `mise x github:c3lang/c3c@0.8.7 -- c3c --version` downloaded `c3-linux.tar.gz` (49.1 MB) from the c3lang/c3c release 0.8.7 and reports C3 0.8.7, git 90de6bb, LLVM 23.1.6.
- Build: `cd /scratch/agent1/darg/U-CW75WD46AEWFTAMM/spike && mise x github:c3lang/c3c@0.8.7 -- c3c build`, 0.7 s for the whole program including the 13.7k-line `gl.c3`; no warnings.
- Run: `LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a -s '-screen 0 1280x720x24' ./out/spike 360 shots` gave GL 4.5 Core Profile Mesa 25.0.7 on llvmpipe (asked for 3.3 core), SDL runtime 3002010 against the binding's 3005000, exit 0. The same without `LIBGL_ALWAYS_SOFTWARE` also works.
- Frame time (1280x720, swap interval 0, -O1): mean 0.58 to 0.83 ms, worst 1.5 to 5.5 ms over 300 to 600 frames; 1.4 to 1.6 ms mean with a readback and BMP write every fifth frame.
- Criterion 1 passes: screenshots show a perspective camera, a box lit per face (diffuse and specular) and intersecting a ground slab, with correct occlusion (depth test); `clip.gif` shows it rotating.
- Criterion 2 passes: four PNG screenshots and a 72-frame GIF clip (no ffmpeg or ImageMagick here; frames written as BMP by SDL, converted with Pillow), commands in the shelf README.
- Criterion 3 passes: the bindings needed no edit; the list of fixes is empty. The version gap showed only as a link failure for `SDL_SavePNG` (SDL 3.4) when called, avoided with `sdl3::saveBMP`; 70 declared functions are absent from libSDL3 3.2.10 (list in the shelf). Findings on the evaluation dimensions are in Harvest.

## Harvest
- [x] (L-VH5YDMTO6IOQF74F) learning: toolchain (C3, mise): `mise x github:c3lang/c3c@0.8.7 -- c3c` fetches the right linux x64 release asset by itself and builds in under a second; nothing to configure.
- [x] (L-QH7BMXYATZWWJVGM) learning: bindings (vendor, SDL3): the SDL3 and OpenGL bindings at bd2c686 compile unchanged under c3c 0.8.7 although they name C3 0.8.1, and a version gap to the library costs nothing until a missing function is called, because an unreferenced `extern fn` emits no link reference. The pomar line's `SDL_GetSystemPageSize` failure is therefore a call, not a declaration.
- [x] (merged into L-QH7BMXYATZWWJVGM) learning: bindings (vendor): the SDL3 binding declares 70 functions absent from SDL 3.2.10 (SDL_SavePNG, SDL_LoadPNG, SDL_GetSystemPageSize, window progress, GPU render state among them); using one is a link-time failure with no compile-time guard, since `sdl3::MAJOR/MINOR_VERSION` are constants of the header, not of the library. Guard with `sdl3::getVersion()` or avoid the function.
- [x] (L-W4Z77A4SPZGU4QU3) learning: bindings (OpenGL): `opengl.c3l` links `GL` though every call goes through `opengl::init(loader)`, so libgl-dev must be installed to link (on CI too), and GL function pointers are null until `init` returns, with no compile-time hint.
- [x] (L-Z4QH5H2XNEHIAUN7) learning: language friction (C3 0.8.7): multi-line string literals need backticks, `float.sizeof` is gone, and `float a = x, b = y;` and `const int W = 1, H = 2;` are refused; the compiler's messages named each problem at the right column, so each cost one edit.
- [x] (L-TT4KOVHUOS4ALAVL) learning: correctness (GL/Mesa): asking for a 3.3 core context under Mesa 25.0.7 returned 4.5 core, so tests that assume the requested version need to read `GL_VERSION`, and nothing here exercised a real GPU driver.
- [x] (merged into L-TT4KOVHUOS4ALAVL) learning: performance (Mesa, not C3): a lit 12-triangle scene plus a ground slab costs about 0.6 to 0.8 ms per frame on llvmpipe at 1280x720, headless; this is a floor for software GL, not a measure of C3.
- [x] (merged into L-TT4KOVHUOS4ALAVL) learning: dev tooling: this host has no ffmpeg or ImageMagick; SDL 3.2.10 has `SDL_SaveBMP` but not `SDL_SavePNG`, so headless evidence goes BMP then Pillow to PNG and GIF.
- [x] (B-QLGHOC5ZWSHJNP4D) backlog: a CI check that lists binding-declared `@cname` symbols absent from the CI runner's libSDL3 (the comparison used here: `@cname` names against `nm -D`), so a call to one fails before runtime; or pin the SDL3 version the line supports.
- [x] decision: none due; D-YD3AIBGP4RRUNQEF stands, since SDL3 with OpenGL works and needed no binding fix.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 spike built with c3c 0.8.7 and the unmodified vendor bindings; ran under Xvfb and Mesa; evidence in the dert shelf c3-sdl3-gl-spike; harvest written
- 2026-12-16 phase execute → finalize
- 2026-12-16 harvested: L-VH5YDMTO6IOQF74F, L-QH7BMXYATZWWJVGM, L-W4Z77A4SPZGU4QU3, L-Z4QH5H2XNEHIAUN7, L-TT4KOVHUOS4ALAVL, B-QLGHOC5ZWSHJNP4D; evidence moved to darg's shelf
