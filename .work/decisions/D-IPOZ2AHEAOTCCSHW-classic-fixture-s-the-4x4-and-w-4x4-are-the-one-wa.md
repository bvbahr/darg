---
status: accepted
date: 2026-12-17
read_if:
  - a test needs the 4x4
refs:
  - src/assets/classic_fixture.pmr#the_4x4
  - src/assets/classic_fixture.pmr#w_4x4
---

# D-IPOZ2AHEAOTCCSHW classic_fixture's the_4x4 and w_4x4 are the one way a test gets the 4x4

## Context
game_fixture, step_rate_test, pilot_test, game_test and overlay_reading_test each built the 4x4 their own way. W's row tasks need the same car in every row.

## Decision
Every test gets the 4x4 from `classic_fixture::the_4x4` or `w_4x4`.

## Why
Separate copies drift: one would pick up a new source while another kept the old one, and a row's figure would then belong to a different car than its neighbour's.

## Consequences
A change to how the 4x4 is built is made in one place, and every test sees it. A test that needs a variant builds it from these two.
