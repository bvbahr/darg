---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you add a reader of vehicle documents
  - you move vehicle code across the simulation's boundary
refs:
  - src/sim/vehicle/assembly.c3
  - src/sim/vehicle/vehicle.c3
  - src/sources/vehicle_source.c3
---

# D-V3M4GWSJACJZ6KCF The assembly and typed vehicle are pure in the simulation; the cache and pack reading live in src/sources

## Context
The assembly of the 4x4 and its typed vehicle need the vehicle sources, and the simulation may read no file (D-F3G7J4PTL2L7V7IN).

## Decision
The assembly and the typed vehicle live in the simulation and are pure: documents and pack files arrive as text and nothing in them can read a file. The cache, the pins and the file reading live in `src/sources`. Sums are made in f64 and handed to Box3D as f32 (D-S67DLKNZNYBBPKGY). The cited tuning takes the pinned commit as a parameter, so the simulation knows no pin. A lookup that finds the key or id it asks for given twice refuses the document (`assembly.c3`'s lookups).

## Why
The simulation's boundary stays whole: what it computes depends only on the text it was given. A document that says one thing twice may hold the wrong one second, so reading the first would weigh or drive a different vehicle than the file describes.

## Consequences
A caller reads the files first and passes them in.
