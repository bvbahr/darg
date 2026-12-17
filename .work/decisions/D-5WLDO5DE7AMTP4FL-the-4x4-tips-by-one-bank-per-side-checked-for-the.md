---
status: accepted
date: 2026-12-17
read_if:
  - you judge W12 on the 4x4
  - you change the tilt fixture's bank
refs:
  - src/sim/tilt_fixture.pmr
  - src/assets/classic_theory_test.pmr
---

# D-5WLDO5DE7AMTP4FL The 4x4 tips by one bank per side, checked for the side it goes over toward

## Context
The box car's centre sits midway between its hubs, so one tipping bank serves both sides. The 4x4's whole-car centre sits off the middle, so the two sides tip at different banks: 49.78° toward +x and 48.02° toward −x.

## Decision
The bank is signed. Each side has its own threshold, derived from that side's distance from the centre to its hubs over the centre height. W12 also checks that the car goes over toward the side it was banked to.

## Why
An unsigned bank with one threshold would pass a car that tipped the wrong way, or one that tipped at the other side's angle. Mutations of both kinds were shown to fail this check.

## Consequences
A tilt row names its side. A vehicle with a centred mass gives the same angle on both sides, which keeps the box car's figure.
