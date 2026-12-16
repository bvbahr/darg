---
created: 2026-12-16
---

# B-DJ4URAKNCE46WWS7 Decide how a body past the 4096-shape stack limit takes mass updates

## Why
Shape calls hold the body's shape list on the stack, so a body past 4096 shapes takes no more with the mass update on (D-PQ5SAHZVM73KPKU7). The assembled chassis (742 shapes) is far below it, but a body that needs more would be refused.

## Done-when
- either a caller that needs more passes an allocator, or it builds with the update off, and then sets the mass data itself as the manual override (the chassis hand-off's way); the choice is recorded where the first such body appears

## Notes
TODO
