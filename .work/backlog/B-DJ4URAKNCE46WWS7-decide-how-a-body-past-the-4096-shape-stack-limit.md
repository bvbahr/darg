---
created: 2026-12-16
---

# B-DJ4URAKNCE46WWS7 Decide how a body past the 4096-shape stack limit takes mass updates

## Why
Shape calls hold a dynamic body's shape list on the stack, so with the mass update on the 4097th shape of a dynamic body is refused (D-PQ5SAHZVM73KPKU7); static and kinematic bodies bypass the cap. The assembled chassis (742 shapes) is far below it, but a dynamic body that needs more would be refused.

## Done-when
- either a caller that needs more passes an allocator, or it builds with the update off, and then sets the mass data itself as the manual override (the chassis hand-off's way); the choice is recorded where the first such body appears

## Notes
TODO
