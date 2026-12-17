---
date: 2026-12-17
read_if:
  - asserting that two bodies have no contact
  - reading b3Body_GetContactData through the binding
refs:
  - src/assets/classic_overlap_test.pmr
---

# L-ABCGM2IOBQZSJTUD Box3D's body contact data lists touching contacts only

## Observation
b3Body_GetContactData lists touching contacts only, speculative points counted, so an empty list says no manifold point formed, not that no contact object exists. The binding has no b3Body_GetContactCapacity to count the ones that are not touching (B-C7Z3UEZNOZGXDOKP).

## Why it matters
A filter test that reads an empty list proves no touching contact, not that the filter kept the pair out of the broad phase. It stops being true once the binding counts every contact.
