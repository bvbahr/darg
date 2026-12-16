---
date: 2026-12-16
read_if:
  - you compare the languages on the toolchain, development friction, FFI, correctness or performance
  - you plan the C3 line's next slice
refs:
  - mise-tasks/check
  - .github/workflows/c3.yml
---

# L-G2JK3LBRQMYUIRJS S1 evidence on the five dimensions: toolchain, window and checks in C3

## Observation
S1 evidence on the five dimensions. Each finding says whether C3 or a library causes it; nothing here has a Goose or pomar figure measured the same way, and none is claimed.

Toolchain. c3c 0.8.7 comes through mise's github backend with its sha256 in mise.lock (mise, not C3); a cold `c3c build` of the 2.3k-line project and of the tests each took 0.7 s, a typecheck-only `-C` run 0.12 s, the binary is 1.0 MB, and 240 frames under Xvfb and Mesa software GL took 0.46 s with the window started and the frame read back. c3c has no formatter and no module-import restriction, so the format check and the simulation boundary are not the compiler's (C3). Run bare, `c3c build` and `c3c test` write `out/` into the checkout unless `--build-dir` and `--output-dir` are given, and `--build-dir` must exist already (C3). GitHub's CI job ran green (on 95d6d60); before it ran, the Debian 13 container steps were replayed in docker with the same pinned image, and that replay found reuse needs the `file` package, which the Debian image lacks (reuse and Debian, not C3).

Development friction. The language's own strictness cost most of the first compile errors: a function returning `T?` returns a fault as `return F~;` and `!` on a non-optional is an error, widening between int, sz and usz needs explicit casts, and an if with an else wants braces around a single statement (all C3). Error messages name the line and the fix, so each took one edit. An `@test` target links no SDL because sources are split across targets in project.json (C3's project model), which is what keeps the headless tests free of a display. Xvfb here has no way to press a key, so the window takes `--demo` to drive itself (the host, not C3).

Formatting (C3's tooling). c3c 0.8.7 ships no formatter, so the line carries one. Two were tried in a cursory look, as the owner asked. clang-format with the gist's C++ settings rewrote C3 syntax (`String? f` became `String ? f`, `=>` became `= >`, `return F~` became `F ~`), so it was dropped. lmichaudel/c3fmt (MIT, v0.3.3, written in C3) understands the syntax and has a check mode; it needs the tree-sitter library, which its script builds with cmake from a git tag, so the line pins the c3fmt commit and the tree-sitter version in toolchain/c3fmt.json and builds it on first use (about a minute; cmake and a C compiler are the cost, the cmake and git of the host, not C3). It needed no fork: tabs, Allman braces, a final newline and no alignment are settings. What it does badly is wrap: a call that does not fit becomes one argument a line, a boolean chain splits mid-call and an array becomes one value a line, so the line limit is 200 and two places are marked `// c3fmt off`. The formatter was young, but the tree it formatted still compiled and passed the same 43 tests.

FFI. The vendored sdl3 binding declares SDL 3.5 and 70 of its functions are absent from 3.2.10; a call to one breaks only the link on an older host (the binding, L-QH7BMXYATZWWJVGM), so the SDL3 check reads the objects' undefined `SDL_` symbols with nm against a list recorded from libSDL3 3.2.10 (nm and SDL3). The gamepad and keyboard-state calls and the GL calls worked as declared, with no binding fix needed; the keyboard state is a bool pointer indexed by an int, so a scancode constdef needs a cast (the binding's constdef, C3). The GL binding links libGL, so libgl-dev is a build dependency (L-W4Z77A4SPZGU4QU3).

Correctness. 43 headless tests pass: elapsed time is `tick/step_hz` exactly for the shipped tuning's rate, two runs of the same commands give poses and velocities whose every component has the same bits, interpolation returns the previous, middle and current pose, the camera eases at the same rate at any frame rate and goes round a reversing subject, and every tuning and look refusal names its dotted key. Bit identity is compared per float component through its bit pattern, because vector `==` is a value compare in which +0 equals -0 (a regression test holds that), and comparing the vector's memory would compare its padding; the first attempt through `mem::equals` and `Type.sizeof` did not compile (C3's library surface, learned from the error). The stand-in body's push, brake, drag and extent are the tuning's `stand_in` section, validated like the rest.

Performance. Nothing was measured. A run of 240 frames under Xvfb finishes in a few seconds, but that is the whole process (window start, software GL through Mesa, readback) and no frame time was isolated, so it says nothing of C3, SDL3 or Mesa separately. The stand-in is a cube, so a frame's cost is the renderer's and says nothing about the physics line. Box3D's cost arrives with S2.

## Why it matters
The milestone judges C3 on its own friction against the same game in other languages; a finding that belongs to mise, SDL3, Mesa or a binding would be charged to the language if it were not separated here.
