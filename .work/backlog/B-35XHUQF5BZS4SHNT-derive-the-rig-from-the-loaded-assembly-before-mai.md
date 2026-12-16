---
created: 2026-12-16
---

# B-35XHUQF5BZS4SHNT Derive the rig from the loaded assembly before main frees the vehicle arena

## Why
main.play frees the vehicle arena after the stage uploads; the assembly lives in it, so a rig derived later would read freed memory.

## Done-when
- the rig is derived from the loaded assembly before the vehicle arena is freed, or the free moves past it
- the pack arena stays freed right after the load, which the assembly survives by test

## Notes
TODO
