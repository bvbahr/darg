---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you add a shape to the chassis body
  - you change the chassis' mass, centre or inertia
refs:
  - src/sim/vehicle/chassis.c3
---

# D-HNHXQOFYHV5ZNVWX The chassis gets its boxes with the mass update off and skelly's mass set last

## Context
D-S67DLKNZNYBBPKGY weighs the 4x4 by skelly's rule, and Box3D sums the masses of a body's shapes itself, in floats, which misses skelly's figures for 742 boxes.

## Decision
`attach` gives the chassis body its boxes with the mass update forced off, whatever shape def it is given, and sets the assembly's mass, centre and inertia last, as a float diagonal about skelly's centre. The caller passes its own filters and friction through the shape def.

## Why
The golden is skelly's weighing, not Box3D's, and the figures must survive whatever shape is added later by a caller who forgot the flag. Setting the mass last also matters because Box3D takes the body's extents from the shapes it holds when the mass is set, so mass set first leaves a zero reach that sleep and continuous collision use.

## Consequences
A shape added to the chassis afterwards with the update on replaces the figures with Box3D's own, so S4 adds the chassis' shapes only through `attach`.
