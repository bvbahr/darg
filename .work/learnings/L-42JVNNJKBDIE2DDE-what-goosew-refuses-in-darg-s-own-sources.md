---
date: 2026-12-16
read_if:
  - a goosew shadow run fails
  - writing Goose that should also build for the browser
refs:
  - mise-tasks/shadow-wasm
  - src/content.goose
  - src/render.goose
---

# L-42JVNNJKBDIE2DDE What goosew refuses in darg's own sources

## Observation
Besides packages, goosew v2026.6-4 differs from the pinned Goose in: `float3` lives in `vec` (the staging adds `import vec;`); the web gfx has no gamepad; physics has no `apply_force_to_center`; `exception::throw` in a guard's else body is refused ("call requires an enclosing nonlocal return target"); its `mat` has no `cz`. Before S1 the tuning, stepper and bindings tests ran unchanged under Node 26; since S1's content.goose they no longer build.

## Why it matters
The shadow job is fully red on main until goosew or darg moves, so its table is read against this list, not as a regression signal.
