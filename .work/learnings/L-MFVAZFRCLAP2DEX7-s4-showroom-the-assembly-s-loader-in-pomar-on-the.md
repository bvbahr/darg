---
date: 2026-12-16
read_if:
  - you write the evaluation of pomar
  - you load parsed text into long-lived values
refs:
  - src/assets/vehicle_load.pmr#Loaded.load
  - src/content/assembly.pmr
  - src/assets/classic_load_test.pmr
---

# L-MFVAZFRCLAP2DEX7 S4 showroom: the assembly's loader in pomar, on the five dimensions

## Observation
- Toolchain: a test file for a module the fixture imports cannot import the fixture (import cycle), so the loader's tests live in a module of their own.
- Development friction: pomar wants a function returning a type of its module declared on the type, and a function of a value plain; a change of loader shape needed several rounds of that rule.
- FFI: nothing here touched the binding.
- Correctness: JSON strings are views of the parsed text, so an assembly built from pack text dangled once the pack arena was freed; the assembly now copies each sidecar's text, and a test frees and overwrites the pack to prove it.
- Performance: the parse trees of vehicles.json (4.6 MB) and the manifest, not the models, take most of the 44.7 MB the load peaks at; the old look took 4.4 MB.
- Separating pomar from Box3D: the showroom and the loader need none of it; only the rig does.

## Why it matters
Each is a cost or a hazard of writing the loader in pomar that the evaluation of the language should count, and the dangling-view and arena-size ones recur wherever bytes are parsed into long-lived values.
