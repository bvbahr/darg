---
phase: finalize
parent: U-FICPOEGLQKZ4SZ6R
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A pomar program built with the pinned v0.1.0 toolchain opens an SDL3 window with a GL context and draws a lit, depth-tested, rotating 3D box with a perspective camera
  - 'Evidence on this host: screenshots and a short clip captured under Xvfb with Mesa, plus the exact build and run commands, linked for the owner through dert'
  - Findings on the five evaluation dimensions (toolchain, friction, FFI, correctness, performance) are listed in the task's Harvest, separating pomar from SDL3, GL and Mesa
---

# task/sdl3-gl-spike

## Purpose
Show that pomar v0.1.0's vendored SDL3 and OpenGL bindings open a window and draw a lit, depth-tested 3D scene on this host, before anything is built on them (D-L2CXEDKE2I65SMW6). Diagnostic: the findings and evidence are kept; the spike code is not the renderer.

## Scope
In: one pomar program in `spike/sdl3-gl/` (a lit, rotating box through a still pillar, perspective camera, depth test), a script that checks, builds and captures it, a release binary the owner can run on a real display, findings in Harvest.
Out: the renderer itself, input beyond Escape and close, a browser build, any edit to pomarlang.

## Context & constraints
- pomar v0.1.0 from the release archive (sha256 checked), unpacked under /scratch/agent2/darg/sdl3-gl-spike/toolchain; not installed into ~.
- SDL3 is the host's Debian package libsdl3-dev 3.2.10+ds-1, installed by the owner; vendor/sdl3.pmr is generated from 3.4.2 headers.
- No display: Xvfb with Mesa llvmpipe. Builds, captures and temporary files under /scratch/agent2/darg/sdl3-gl-spike.

## Next
Delivered. The learnings above are harvested as L-76IBTBK4DWDLS3M5 (toolchain), L-L4QOBY5Y7ZUK4JIV (line-leading operator), L-C3CAWMSP5DYYDVDO (bindings) and L-LU2CLSSDKTKH7B4P (friction and performance); the SDL3 question became D-GLYVNFVVMUSZ3XRD. spike/sdl3-gl/ stays until S1's window step replaces it.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
Links (darg's dert shelf, gpc21:/opt/coding/share/darg/sdl3-gl-spike):
- stills, clip, logs: http://10.11.1.21:8766/_/s/mygh2igu6v
- clip (240 frames at a fixed 60 Hz step, every 4th, 4 s): http://10.11.1.21:8766/_/s/hh73e4npnh
- release binary facts (file, ldd, NEEDED, glibc and SDL symbols, sha256): http://10.11.1.21:8766/_/s/7wrtzc7v45
- pomar probes (line-leading operators, a 3.4-only SDL call, reproducibility): http://10.11.1.21:8766/_/s/j35ev47tfu

Pins:
- pomar v0.1.0, `gh release download v0.1.0 -R bbodi/pomarlang -p 'pomar-0.1.0-linux-x64.tar.gz' -p SHA256SUMS.txt`, `sha256sum -c --ignore-missing SHA256SUMS.txt` OK (96cd995a…3a99), unpacked to /scratch/agent2/darg/sdl3-gl-spike/toolchain.
- SDL3: Debian libsdl3-dev / libsdl3-0 3.2.10+ds-1 (`pkg-config --modversion sdl3` = 3.2.10), installed by the owner; no source build.
- GL: Mesa 25.0.7-2+deb13u1 llvmpipe (LLVM 19.1.7), "4.5 (Core Profile)", under Xvfb `-screen 0 1024x768x24 +extension GLX`.

Commands, from the worktree top:
- `spike/sdl3-gl/spike.sh check`: `pomar fmt --check .` and `pomar check . --deny-warnings`, clean (check.log).
- `spike/sdl3-gl/spike.sh build`: debug /scratch/agent2/darg/sdl3-gl-spike/build/box and release /scratch/agent2/darg/sdl3-gl-spike/dist/darg-sdl3-gl-spike (build.log).
- `spike/sdl3-gl/spike.sh capture <folder>`: `xvfb-run … darg-sdl3-gl-spike -frames 240 -capture … -every 4`, then PNG stills and clip.gif (capture.log).
- `xvfb-run -a -s "-screen 0 1024x768x24 +extension GLX" timeout -s INT 5 /scratch/agent2/darg/sdl3-gl-spike/dist/darg-sdl3-gl-spike`: the default mode runs until it is closed; SIGINT reaches it as SDL's quit event and it closes cleanly (interactive.log).

Criterion 1 (window, GL context, lit depth-tested rotating box, perspective camera): met. The stills show three face shadings from the directional light, the box turning between frames, perspective foreshortening, and the pillar's seam through the box with face culling off. The program checks `glGetError` every frame (0 throughout). In pixels.log, every frame's corner equals the clear colour (13, 15, 23) and the centre pixel is lit box colour.

Criterion 2 (screenshots, clip, exact commands, dert links): met, above.

Criterion 3 (findings on toolchain, friction, FFI, correctness, performance, pomar kept apart from SDL3, GL and Mesa): met, in Harvest; each line names its dimension and whose effect it is.

Release binary for the owner's display (binary.txt): `ELF 64-bit LSB pie executable, x86-64, dynamically linked, not stripped`, 151,136 bytes, sha256 16d72a4110ab8a87f2498c80f081c5f7374cee208bb491b97f9ca88a771d1e48.
- NEEDED: libSDL3.so.0, libm.so.6, libc.so.6. Everything else ldd lists (X11, Wayland, PipeWire, Pulse, ALSA, libdecor, …) is pulled in by Debian's libSDL3, so installing package libsdl3-0 >= 3.2.0 brings it. Its 16 SDL imports all exist since SDL 3.2.0; tested with 3.2.10.
- GL is not linked: vendor/gl's loader dlopens libGL.so.1 (or libOpenGL.so.0) at run time, so the machine needs libgl1 plus a driver with OpenGL >= 3.3 core (GlWindow asks for 4.6, then 3.3).
- glibc: needs GLIBC_2.34 (`__libc_start_main`, `dlopen`, `dlsym`) and 2.33 (`stat`), so glibc >= 2.34: Debian 12, Ubuntu 22.04, Fedora 35 or later. The tighter bound is libsdl3-0 itself: Debian 13 and Ubuntu 25.04 are the first to package it.
- Running it: `./darg-sdl3-gl-spike` opens an 800x600 window until it is closed or Escape is pressed. `-frames N -capture DIR -every K` is the headless capture mode.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [x] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: toolchain (pomar): the v0.1.0 archive (40 MB unpacked) runs in place with no install; `pomar doctor` finds std, vendor and rt beside the binary and passes. The archive is checksummed, but nothing checks it against a signature.
- [x] learning: toolchain (pomar): build speed. A debug build of the spike (14k lines with std and vendor) takes 60 ms warm. The first build compiles vendor/gl's loader.c through cc (~260 ms) and caches it. A release build (cc -O2, LTO) takes 1.3 to 2.4 s. Debug binary 988 KB, release 151 KB, neither stripped.
- [x] learning: toolchain (pomar): `pomar doctor` and `pomar run` build in /tmp (pomar-doctor-*, pomar-run-*) whatever TMPDIR says; `pomar build -o` does not. The C object cache follows XDG_CACHE_HOME (default ~/.cache/pomar), which spike.sh points at scratch.
- [x] learning: toolchain (pomar): two release builds of the same source differ byte for byte (pomar-probes.log). Release artefacts cannot be checked by rebuilding them.
- [x] learning: toolchain (pomar): error messages name the fix. "write ${Fixed.from(x, 2)} instead of ${x:.2}", "did you mean as_bytes", and the rule that a function returning a module type is declared on it (`Options.parse`). One miss: `flags.get(frames)` gave "get needs an Array" instead of pointing to `frames.get(&flags)`.
- [x] learning: correctness (pomar): a line that starts with a binary operator begins a new statement. `let b = a` followed by a line `- 1` compiles with no warning under `--deny-warnings` and drops the `- 1` (prints 3). A line starting `* x` is read as a dereference, and is caught only because the type is not a pointer. Long expressions must break after the operator. This is the one silent-miscompile class found.
- [x] learning: correctness (pomar): what the checker enforced in the spike: the own GlWindow must be closed on every path, `#alloc` and `#unsafe` mark every GL and SDL call that allocates or is raw, and `?T` replaced the 0 and "" sentinels for the -frames and -capture options.
- [x] learning: FFI (pomar vs SDL3): vendor/sdl3.pmr is generated from SDL 3.4.2 headers. 29 of its 708 bound functions are missing from Debian's 3.2.10 (e.g. SDL_GetSystemPageSize, SDL_LoadPNG, SDL_SavePNG, SDL_SetWindowProgressState, GPU render state). Only referenced externs are linked, so the spike and pomar's own gl and sdl3 examples link and run on 3.2.10. Calling one of the 29 passes `pomar check` and fails at link with ld's "undefined reference", which names the .pmr line. pomar records no minimum SDL version per binding.
- [x] learning: FFI (pomar): everything the spike needed crossed cleanly through vendor/: sdl3::GlWindow (24-bit depth, double buffer, core context, vsync flag), poll and pressed, gl::program, uniform, gen_*, buffer_f32, attrib_f32, uniform_mat4 (std/vecmath Mat4 is column-major as GL wants), read_rgb, error_code. No local extern was needed. Raw calls (viewport, clear, enable, use_program, uniform3f) stay `#unsafe` at the call site; the safe layer is thin.
- [x] learning: FFI (GL/Mesa): vendor/gl's loader.c dlopens libGL at run time, so libGL is not in the binary's NEEDED; a missing driver shows up at window open, not at load. llvmpipe hands out 4.5 core for the 4.6 request.
- [x] learning: friction (pomar): std has no image writer (PNG lives in examples/lib/png.pmr, outside std and vendor), so frames go out as PPM and Python/PIL makes the PNGs and the GIF. ImageMagick and ffmpeg are absent on gpc21.
- [x] learning: friction (pomar): `pomar fmt` realigns `=` columns of neighbouring lets on every edit, and `fmt --check` in spike.sh catches it.
- [x] learning: performance (Mesa/Xvfb, not pomar): clear to glFinish for two 36-vertex boxes at 800x600 on llvmpipe takes 0.25 to 0.55 ms a frame. Xvfb has no vblank, so vsync does not throttle (about 2,600 frames a second in the default mode). pomar's own share is not measurable at this size.
- [x] learning: SDL3 (not pomar): SDL turns SIGINT into its quit event, so the default loop ends cleanly under `timeout -s INT`. Escape works through the same poll path, but no key could be injected under Xvfb (no xdotool), so it is untested.
- [x] backlog: Before a pomar bump, regenerate or check vendor/sdl3 against the SDL3 version the line targets, or pin libsdl3 >= 3.4 for the renderer. Decide which before the renderer calls anything past 3.2. → owner decided: D-GLYVNFVVMUSZ3XRD

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 toolchain v0.1.0 unpacked and checked; SDL3 switched from a source build to the owner's libsdl3-dev 3.2.10 before any build began
- 2026-12-16 spike/sdl3-gl draws the lit, depth-tested box under Xvfb; release binary built for the owner's display
- 2026-12-16 evidence captured from the final release binary; findings listed in Harvest; spike.sh keeps pomar's cache on scratch
- 2026-12-16 phase execute → finalize
