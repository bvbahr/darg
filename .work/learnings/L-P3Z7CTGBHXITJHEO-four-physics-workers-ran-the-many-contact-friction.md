---
date: 2026-12-16
read_if:
  - you change the physics workers
  - you change the friction callback
refs:
  - physics/worker_callback_test.pmr
  - src/sim/workers_fixture.pmr
---

# L-P3Z7CTGBHXITJHEO Four physics workers ran the many-contact friction callback with the same bodies as one, but the shipped callback's thread use is not shown

## Observation
With a 400-box pile, 2406 touching contacts after 1 s: every one of 180 steps above 80 contacts ran more tasks with 4 workers than with 1, and every body's transform is bit-identical. A test-only C probe wrapping a copy of the product rule saw 2496 calls on 4 threads, none off the bitwise product. The shipped callback's emitted C is pure (no call, allocator or global).

## Why it matters
Physics tests cannot import the sim and the sim cannot read thread ids, so the shipped `mix_friction` itself is not shown on several threads; the proof is partial. darg ships workers = 1.
