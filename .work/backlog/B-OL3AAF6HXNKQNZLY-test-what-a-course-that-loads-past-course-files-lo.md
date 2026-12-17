---
created: 2026-12-17
---

# B-OL3AAF6HXNKQNZLY Test what a course that loads past course_files::LOAD_BYTES does

## Why
LOAD_BYTES is an allowance in the generation arena's size, measured and not bounded, not a cap anything enforces: the course loads into the shared generation arena, so a modder's course past it takes room meant for the rest of the generation, and what then fails, and where, at start or on a reload, no test shows.

## Done-when
- a test shows what a course loading past LOAD_BYTES does, at start and on a reload
- it is decided, and recorded why, whether the course load gets a limit of its own that refuses with the limit named, leaving a reload's drive untouched

## Notes
Found in world-arenas (U-YMEUR454W3L6Z5UU); D-OUFCTJOUZQIQNL2Z is the world's side.
