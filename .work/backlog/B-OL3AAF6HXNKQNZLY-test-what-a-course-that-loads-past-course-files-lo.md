---
created: 2026-12-17
---

# B-OL3AAF6HXNKQNZLY Test what a course that loads past course_files::LOAD_BYTES does

## Why
The course's load arena is a fixed cap of 4 MB, measured and not bounded, as the world's was before world-arenas. A modder's larger course reaching it would fail in a way no test shows, at start or on a reload.

## Done-when
- a test loads a course past LOAD_BYTES, at start and on a reload, and shows a refusal that names the limit and leaves a reload's drive untouched

## Notes
Found in world-arenas (U-YMEUR454W3L6Z5UU); D-OUFCTJOUZQIQNL2Z is the world's side.
