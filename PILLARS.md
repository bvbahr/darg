---
read_if:
  - you are deciding whether a value belongs in content or in code
  - you add a check, a hook or a lint, or weigh a short-term fix against a lasting design
  - you write or review a doc, a comment or a pull request
  - you add a way for content to change content
---

<!--
SPDX-FileCopyrightText: Björn Roberg
SPDX-License-Identifier: EUPL-1.2
-->

# Pillars

darg adopts five of its siblings' pillars. Each states why and cues the file that holds it, so the rule cannot drift from what enforces it (D-VYHUNOROGJHUMLAJ).

## Content holds values, code holds mechanisms

A designer's number that sits in code is a number only a programmer can change, and an agent that finds one copies the habit. So tuning lives in validated JSON, loaded at start. A literal is fine only for an impossibility, a unit conversion or a mechanism limit, as a named constant.

Bad content is an error at load, and never a silent fallback: a fallback hides a mistake as a game that merely feels wrong, and agents copy the fallbacks they find. The loader names the offending key and refuses the whole file, and a test holds each refusal.

## Zero drift

A sentence that a code change can make false, without anyone touching it, will eventually be false, and readers act on it. So code owns what and how, kept true by types and tests, and prose holds the why. Prose cues code by path and symbol, and a superseded sentence is replaced, never amended.

The same goes for facts: a pin has one declaration, and what is fetched is verified against it. The C3 compiler is pinned by the checksum in `mise.lock`, the vendored bindings by the commit and tree digests in `toolchain/vendor.json` (D-73CFM6YJXEGNM6FO), Box3D by the gitlink of the submodule `physics/box3d` against the revision `toolchain/box3d.json` records with where it was read from, the minimum SDL3 by the symbol list recorded beside it, and the vehicle sources by digest in `toolchain/vehicle-sources.json`; `mise-tasks/pins` and `mise-tasks/sdl3` fail on a copy that differs from its pin, since a pin that nothing compares is only a hope.

## A maintainable design over short-term churn

Tech debt compounds, so the proper design now is cheaper than the shortcut and its interest. Where a trade-off is made, its reason is recorded in a decision (`.work/decisions/`), which `dp check` keeps well formed in the pre-commit hook (`.githooks/pre-commit`).

## Static analysis gates every commit

A defect found before a test or a player costs least. `mise-tasks/check` holds the checks every commit must pass, and `.githooks/pre-commit` blocks a commit that fails it; a pull request is blocked the same way by `.github/workflows/c3.yml`, which runs the same task. Each check has a task that shows it refusing, since a check never seen to fail may check nothing.

A commit that touches only records would otherwise pay minutes for checks that cannot fail on it, and an agent's tool call times out first. So `mise-tasks/check` skips, in the hook's copy of what is staged only (a working tree can hold an ignored file the key does not see), a step that passed before on the same inputs, which `toolchain/checks.json` names for each step, and an input a step reads but does not name would pass unseen, so the driver runs each step that names its inputs under strace and fails one that opens a file it does not name, in the run that has it.

| What is held | What enforces it |
|---|---|
| Every target compiles | `mise-tasks/compile`, `c3c -C build` over each target in `project.json` |
| The simulation reaches no device, window, renderer, clock or file | Two checks against our own code reaching these by accident (not against code written to evade them): `mise-tasks/boundary` refuses the routes it names (an allowlist of what `src/sim` may import, module aliases, `$$` builtins, `@syscall`, `$eval`, `$expand`, `@export`, `@init`, `@finalizer`, extern, the `rand` macros) and names the source line, shown by `mise-tasks/boundary-test`; `mise-tasks/sim-symbols` compiles `src/sim` with the physics binding it imports, and nothing else, and keeps only what its functions reach, whose undefined C functions are the audited list of the shared config and which keeps no forbidden module of the standard library, shown by `mise-tasks/sim-symbols-test`. Both read the forbidden modules from `toolchain/sim-boundary.json` |
| The simulation may import the physics binding and reach only the Box3D functions on one audited list, which refuses by name the clock, scheduling, files, recording, the profile and the dumps | `toolchain/sim-boundary.json` (`physics_allowed`, `physics_refused`), read by `mise-tasks/boundary` (an extern in `src/physics` only for a listed name, a stale listing, no `darg::physics` module elsewhere) and by `mise-tasks/sim-symbols` (the compiled simulation leaves only listed Box3D functions undefined); a list that names a refused function stops both; shown by `boundary-test` and `sim-symbols-test` |
| Every world comes from `darg::sim::world::create`, which installs the validated settings and the product friction rule | `mise-tasks/world-routes` refuses raw world creation and rule replacement outside the constructor, the binding and the controls of `physics_friction_tests.c3`, shown by `mise-tasks/world-routes-test`; a setting outside its range (sub-steps 1 to 1000, workers 1 to 32) is the tuning loader's refusal, held by `tuning_tests.c3` |
| The minimum SDL3 | `mise-tasks/sdl3`, the objects' undefined `SDL_` symbols against `toolchain/sdl3-<version>-symbols.txt`, shown by `mise-tasks/sdl3-test`; CI links against that version |
| Pins, and that the manifest lists every binding | `mise-tasks/pins`, shown by `mise-tasks/pins-test` |
| A step runs for each change that could make it fail, a pass is recorded only on the inputs it was run on, and a step opens only files its inputs name | `mise-tasks/check` over `toolchain/checks.json`, shown by `mise-tasks/check-test` for records, a source, a test, content, a task, a pin and the toolchain, and for a step that opens a file it does not name |
| The pre-commit hook checks Box3D at the commit's gitlink, whatever the checkout has out | `.githooks/pre-commit`, shown by `mise-tasks/hook-test` in real commits of a throwaway repository |
| Box3D's contact filter and pre-solve callback stay unbound (D-PV3AU6XJN4FGTJT5) | `mise-tasks/unbound`, shown by `mise-tasks/unbound-test` |
| Licences | `reuse --include-submodules lint` |
| The vehicle sources | `mise-tasks/vehicle-sources-test` |
| A smoke run that times out ends its whole process group, reads only a status that ends in its newline and keeps its frames to itself | `mise-tasks/smoke-test`, which first shows that killing the leader alone leaves Xvfb running |
| Bad content is an error at load | the loaders' refusal tests in `src/tests` |
| Format | `mise-tasks/format --check`, lmichaudel/c3fmt pinned in `toolchain/c3fmt.json` and configured by `.c3fmt`; `mise run format` formats |

Where the Goose line had a check that C3 cannot match, it is named here, with the substitute. C3 has no rule that keeps one module from importing another, so the boundary is two checks and not the compiler's refusal: a scan of the source refuses the named routes, and the simulation compiled alone shows the ordinary functions it reaches, which a scan of C3's source cannot be complete about (`@builtin` macros need no import, a module alias renames a path, a doc comment can hide what follows it). The compiled one is a standalone -O0 library, not the game's -O1 executable, so neither sees a macro that only callers outside `src/sim` expand: that expansion exists only in the caller's compilation. C3 has no formatter of its own, so the format check depends on a third-party one, built from its pinned commit with cmake and a C compiler; it is young (v0.3.3), wraps what it cannot fit badly, and `// c3fmt off` marks the few places that must stay as written. `dp check` runs in the local hook only.

## Typed moddability: a mod states only what it changes

A mod that restates content to change part of it freezes the base as of its writing, so a later change to the base is lost without an error. Content is therefore typed and loaded whole, with every key known, so an override can later name only the keys it changes and clash loudly on the rest. No mod mechanism exists yet; typed partial overrides arrive with the drivable vehicle, on the content loader.
