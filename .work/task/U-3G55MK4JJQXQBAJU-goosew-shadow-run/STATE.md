---
phase: finalize
parent: U-H2GKZYCQLINLK324
owner:
  - claude
created: 2026-12-16
success_criteria:
  - goosew is pinned (release tag and archive digest) and fetched outside the repo, locally and in CI
  - darg's headless tests are compiled with goosew and run under Node; what builds and what fails (the physics package's C, the stdlib differences) is recorded with the exact errors
  - A CI job on pull requests runs the shadow build and reports its result without ever failing the PR
---

# task/goosew-shadow-run

## Purpose
The owner wants darg's code shadow-run through goose-to-wasm (goosew), a third-party Goose compiler targeting WebAssembly, to learn early what a browser build (B-6FX6H4Z5KAKNEGJ6) would hit, without gating anything.

## Scope
In: a spike that runs darg's code (read from `origin/slice/toolchain-loop-ci`, `ba479da`) through goosew, records what builds and runs, and designs the CI job (DESIGN.md).
Out: adding the job or the pin file to the repository (`ci.yml` is still changing on S1's branch); any change to darg's sources; a Wasm physics backend.

## Context & constraints
Shadow only: nothing here gates a pull request. goosew is third-party (Apache-2.0); its archive is untrusted and lives under `/scratch/$USER/darg/U-3G55MK4JJQXQBAJU/goosew/`, of which only `bin/goosew` and `host/web` were run. Node here is 26.12.1, the documented runner.


## Next
Third astra review, then mark PR #3 ready and merge; then finalize (harvest the spike's lines).

## Evidence
Job added against main at `2af785a`. `mise run shadow-wasm` from an empty build dir: the digest check passed, and all six steps are red on main as it now is. The no-physics build, green in the spike, now fails on `src/content.goose` (S1's `exception::throw` in `share`, `between`, `direction`, `color`): `error: call requires an enclosing nonlocal return target`, 8 times. `check tests.goose` and the physics build fail on `apply_force_to_center` as before; `check darg.goose` fails on `src/render.goose:160` (`r.cz`, goosew's `mat` has no such member). A tampered cached archive is refused and removed. `float3` needs no source change: the staged copy adds `import vec;`, so darg's sources are untouched.

Pin: release `v2026.6-4`, asset `goose-to-wasm-v2026.6-4-linux-x64.tar.gz`, sha256 `aa139a0d5998bedd1c5a1320d0f75e711ad1877dcd0c7f751a0dadbc18cd908c` (computed on the downloaded bytes; GitHub's release digest says the same). `goosew --version`: `goose-to-wasm v2026.6-4 (Goose v2026.6)`. `node --version`: `v26.12.1`.

**Packages: goosew has no package fetching.** On the unmodified sources:
- `goosew --check src/tests.goose` exits 1: `src/tests.goose:10:8: error: remote package sources are not yet supported; a package source must be a path`, and `src/sim.goose:12:8: error: blessed packages are not yet supported: remote package retrieval is not implemented` for every plain `import physics;` / `import gfx;`. The same for `src/darg.goose` (gfx and physics). Building with the default stdlib gives the same errors.
- A package given as a local path does resolve: with the pinned `goose_physics@805ad86` cloned and `import physics from "<path>";`, `--check` passes.

**Native C is not a path for packages.** `goose_physics` declares 502 `extern "gs_phys_*"` functions over Box3D (C, built by CMake through `physics.build`: `cmake_target = "goose_physics"`; its `third_party/box3d` is an empty directory in a plain clone, so it is a submodule or fetched at build).
- `--target wasm-direct` (the default) on the path-imported package: 7 errors, e.g. `physics.goose:662:47: error: wasm: host imports accept numeric, bool, slice and reference parameters only: 'create_world' parameter 'def' has type 'physics::WorldDef'` (help: `or compile with --target native`). Handles passed by value (`World`) are refused too (`destroy_raw`, `step_raw`).
- `--target c --run` on the same: C is emitted, and the link fails: `undefined reference to 'gs_phys_create_world'` (also `gs_phys_error`, `gs_phys_world_destroy`, `gs_phys_world_step`, `gs_phys_body_apply_force_to_center`). goosew does not build or link the package's `physics.build` CMake target. Linking Box3D natively would be a manual job, and is not a browser path in any case (Box3D under Emscripten is the unverified part of B-6FX6H4Z5KAKNEGJ6 and no goosew mechanism links C into Wasm; its `ffi` module only reads memory a C library owns).

**goosew's own stand-ins (`stdlib-web`, used with `--stdlib <root>/stdlib-web`).** It ships `physics`, `gfx`, `audio`, `ui` as drop-in modules over `host/web/` JS: physics is "pure-JS 3D rigid-body physics" (box shapes only, 829 lines of `physics.js`), gfx is WebGL2 with JSPI. Same `gs_phys_*` extern names as the C package, but 18 of its 502. Missing here: forces and impulses, joints (the wheel-joint fixture of the W slice), raycasts, shapes other than box, sensors/events.
- Staging copy of `src/` with the two `import x from "..."` lines turned into `import physics;`/`import gfx;`, `--stdlib stdlib-web`:
  - `goosew --check src/tests.goose`: `src/tuning.goose:15:31: error: unknown type: float3` (x5). goosew keeps `float3` in `vec`, so tuning.goose needs `import vec;` (upstream gets it some other way; not found, upstream `math` and `std` do not define it).
  - after `import vec;`: `src/sim.goose:67:14: error: no overload matches this call's argument types and count: 'apply_force_to_center(physics::Body, vec3<f32>, bool)'; note: no function named 'apply_force_to_center' is in scope`. That is the only error for the tests entry.
  - With a shim in the staged copy only (the force emulated as a velocity change of `F*dt/mass` with mass from density and half extents): `--check` passes, `goosew src/tests.goose --stdlib stdlib-web -O2 -o tests.wasm` builds (313 KB), and `node run.mjs` (host `runGoose` with `content/tuning.json` in the files option) prints 47 `ok` lines, no FAIL, `all checks passed`, exit 0. Every darg test, including the push-direction and same-world determinism checks, passes on the JS physics; whether the numbers match Box3D is untested (the shim changes the force model).
  - No physics at all (a staged entry importing `tests.tuning_tests` and `tests.input_tests`, which cover tuning load, stepper and bindings, with only the `import vec;` fix): builds (279 KB) and runs, 36 `ok`, `all checks passed`, exit 0.
- Windowed entry (`src/darg.goose`), staged the same way: the only errors are the gamepad calls, `src/devices.goose:20:54: error: unknown name 'AXIS_LEFT_X'` (also `AXIS_RIGHT_TRIGGER`, `AXIS_LEFT_TRIGGER`, and `no function named 'gamepad_axis' is in scope`). With the three axes stubbed to 0.0 it checks and builds (`darg.wasm`, 152 KB). `gfx::open`, `frame`, `delta_time`, `key_down`, `key_pressed`, `begin_screen`, `end_pass` all resolve. Not run: it needs a browser (WebGL2 and JSPI), which Node does not give.

**What it would take for physics under Wasm** (the browser build's sim): goosew's JS physics already runs darg's whole headless test suite once `apply_force_to_center` exists. The 4x4 wants more than that (wheel joints, suspension, raycast or sphere-cast wheels, per-body tuning), none of which `stdlib-web` physics has, so the sim would need either (a) contributions to goosew's JS physics, which is a different engine with different behaviour than Box3D, so darg's tuning would not transfer and the headless tests would pin the wrong engine; (b) Box3D compiled to Wasm and bound through goosew's host-import mechanism, which needs by-value structs (`WorldDef`, handles) wrapped as `const T&` and the C layer built with Emscripten or clang `wasm32`, or (c) staying off the sim in the browser (server or worker). Not tried: (b).

DESIGN.md has the job, the pin file and the task; the task was run end to end from an empty `DARG_BUILD` against `ba479da`: the digest check passed, the no-physics build and run passed, the other four steps failed with the errors above.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning (L-BIZXPJFFMYXZBCET): goosew v2026.6-4 cannot fetch Goose packages (`remote package sources are not yet supported`, `blessed packages are not yet supported`); only path imports resolve. darg's pinned-by-commit `import x from "github.com/...@sha"` therefore never builds under it unmodified, and a shadow or browser build needs a staging step (or goosew gaining package retrieval).
- [x] learning (L-BIZXPJFFMYXZBCET): goosew's `stdlib-web` physics is a pure-JS box-only engine with 18 of the C package's 502 `gs_phys_*` functions, no forces, joints or raycasts. darg's whole headless suite passes on it once a force is emulated (47 checks), but it is not Box3D, so it cannot stand in for the 4x4's physics or share its tuning.
- [x] learning (L-BIZXPJFFMYXZBCET): goosew's `--target c` emits C but does not build or link a package's CMake target (`undefined reference to 'gs_phys_create_world'`), and its Wasm host imports refuse by-value structs and handles (`host imports accept numeric, bool, slice and reference parameters only`); Box3D reaching the browser through goosew would need a hand-written `const T&` binding layer.
- [x] learning (L-42JVNNJKBDIE2DDE): source differences goosew shows in darg's own code: `float3` needs `import vec;` (tuning.goose), the web gfx has no gamepad (`gamepad_axis`, `AXIS_*`), and physics has no `apply_force_to_center`. The tuning, stepper and bindings tests (36 checks) run unchanged under Node 26.
- [x] backlog: add the goosew shadow job (`toolchain/goosew`, `mise-tasks/shadow-wasm`, `.github/workflows/shadow-wasm.yml`).
- [x] learning (L-42JVNNJKBDIE2DDE): on main (`2af785a`) goosew v2026.6-4 also refuses S1's `content.goose` (`call requires an enclosing nonlocal return target` on `exception::throw` in guard-else bodies) and `render.goose` (`mat` has no `cz`), so the no-physics tests no longer build; the shadow run is fully red until goosew or darg moves.
- [x] backlog (noted on B-6FX6H4Z5KAKNEGJ6): record the goosew route (browser build through `stdlib-web` gfx and JS physics) beside the Emscripten route, with the physics gap above as the deciding factor; decide whether a browser sim must be Box3D.
- [x] backlog (B-HXWIJZNUNODZQZXX): try Box3D to Wasm bound as goosew host imports (route b above), a bounded spike, if the browser build proceeds.
- [x] backlog (B-7ZC3ISYVL3LSBR6Y): when the W slice adds wheel joints, the shadow run will fail on them; decide then whether the sim keeps a physics-free test entry that goosew can run.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 shadow run done: goosew v2026.6-4 pinned (sha256 aa139a0d5998); tuning, stepper and bindings tests run under Node; physics and gfx do not build unmodified; CI job designed in DESIGN.md
- 2026-12-16 shadow job added (workflow, pin, task); first local run all red on main (content.goose exceptions)
- 2026-12-16 review fixes: Node pinned to 26.12.1, all four json files staged (derived from the tests' string literals), per-run temp dir, atomic verified fetch (mise-tasks/goosew-fetch), skipped runs, split cache restore/save, quoted globstar, fence newline
- 2026-12-16 re-review (astra, FIX): the archive's folder is named for its digest, so another pin of the same tag cannot swap it under a reader; DESIGN.md matches the job
- 2026-12-16 astra APPROVE on the third review; harvested
- 2026-12-16 phase execute → finalize
