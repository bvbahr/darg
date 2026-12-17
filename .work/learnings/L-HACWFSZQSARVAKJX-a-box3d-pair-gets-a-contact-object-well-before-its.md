---
date: 2026-12-17
read_if:
  - a test that expects no contact object near a surface
  - Box3D speculative distance and margins
refs:
  - physics/binding_calls_test.pmr
---

# L-HACWFSZQSARVAKJX A Box3D pair gets a contact object well before its manifold has points

## Observation
A dynamic cube with 0.5 m half-extents over static ground gets a contact object at a gap of up to 0.11 m. That is the speculative distance on each box plus the static and dynamic margins. Its manifold gains points only within 0.02 m.

## Why it matters
"No contact object" is a much stricter claim than "not touching". A body resting near another body, or passing near it, has a contact object long before any force acts. So a test that expects none must keep the bodies well apart, or filter the pair. The figure moves with Box3D's speculative distance and its margins.
