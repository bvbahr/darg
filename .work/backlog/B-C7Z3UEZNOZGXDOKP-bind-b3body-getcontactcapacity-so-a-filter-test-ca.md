---
created: 2026-12-17
---

# B-C7Z3UEZNOZGXDOKP Bind b3Body_GetContactCapacity so a filter test can assert no contact object exists

## Why
A collision-filter test can only assert that no touching contact formed (b3Body_GetContactData, L-ABCGM2IOBQZSJTUD), not that the filter kept the pair out of the broad phase entirely.

## Done-when
- the binding exposes the body's contact capacity, and the classic overlap test asserts no contact object between a wheel and the chassis

## Notes
From task wheel-overlap (U-RKCDNFYKVR64TCAR).
