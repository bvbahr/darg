---
created: 2026-12-16
---

# B-QOJYAXTBI3VQBXD5 A per-sub-step normal-impulse measure that meets the momentum check

## Why
TODO: the need or problem, and who has it.

## Done-when
- the load measure agrees with the whole car's momentum within the check's bound on a rolling car
- friction has a matching measure

## Notes
Read the relaxed normal impulse after the relax pass, or another valid per-sub-step measure, before W5 asserts dynamic loads. The check to meet is `rest_fixture::load_matches_the_momentum`, now recorded only (26 % off on a rolling car). Friction is read the same way, as the last sub-step's `friction_impulse`, with no total, so W5's lateral figures need the same fix.
