---
status: accepted
date: 2026-12-16
read_if:
  - you build the 4x4's bodies or change what counts as chassis
  - you compare a body's mass, centre or inertia with skelly's
refs:
  - src/content/assembly.pmr#Assembly.build
  - src/content/mass.pmr#Rigid.of
  - src/content/mass.pmr#disc_inertia
  - tools/skelly-golden/classic_4x4_golden.json
  - src/assets/pack_test.pmr
---

# D-VRTCDD5O35MVZPRB The 4x4 is one chassis body of 71 fittings less the road wheels plus the stowed spare, and four road-wheel bodies

## Context
skelly weighs the whole build as one (1687.0 kg dry), but the vehicle drives on four wheel bodies, so the partition decides what each body's mass data is. The partition is darg's, since skelly's rule is applied to whatever parts it is given.

## Decision
The chassis is the blueprint's 71 fittings without the four road wheels, plus the stowed spare as rigid kit. Each road wheel is its own body with darg's solid-disc inertia, which skelly does not supply and src/assets/pack_test.pmr tests on its own. The chassis follows skelly's rule (mass spread over boxes by volume, accumulated in f64). The golden taken from skelly's own code at the pin guarantees the chassis, the whole build, the wheel mass and the hub positions, and nothing more. A release site the blueprint does not fit is dropped only if it names no skelly item; one that does is drift between the sources and is refused. The typed vehicle hands the assembly its fittings with their mirror and stowed wheel.

## Why
The whole-build row of skelly's golden spreads each part's mass by part, so it cannot be had from chassis and wheel bodies alone, and the bodies S4 builds are what must match. Summing in f32 drifted past 0.5 % on 742 boxes. Refusing a named but unfitted item keeps the two pinned sources agreeing instead of silently losing mass.

## Consequences
- S4 builds its bodies from this partition; the 742 chassis boxes are its to measure.
- The Box3D read-back of the chassis equals the assembly's figures because every shape is added with the mass update disabled; one added with it on would replace the override (L-TZDGHK2MIBRSVCAG, shown in src/assets/pack_test.pmr).
