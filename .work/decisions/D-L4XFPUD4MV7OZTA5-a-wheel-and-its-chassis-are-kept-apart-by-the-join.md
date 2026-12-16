---
status: accepted
date: 2026-12-16
read_if:
  - wheels collide with the body they are joined to
  - building the 4x4's wheels on a multipart body
refs:
  - src/wheel.goose#joint_def
  - src/tests/bump_tests.goose
---

# D-L4XFPUD4MV7OZTA5 A wheel and its chassis are kept apart by the joint's filter

## Context
Tyres overlap the body's wheel arches as the suspension travels.

## Decision
The wheel joint's collide_connected stays false, and no collision filter groups are added for the box car.

## Why
In W6 the tyre spheres overlap the tub by up to 0.23 m and a fender probe by 0.17 m with no wheel-chassis contact: the joint's filter covers bodies joined directly to the wheel.

## Consequences
It does not cover parts not joined to the wheel. A multipart 4x4 needs its own check, in S4.
