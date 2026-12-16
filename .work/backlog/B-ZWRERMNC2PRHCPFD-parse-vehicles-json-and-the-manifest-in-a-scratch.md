---
created: 2026-12-16
---

# B-ZWRERMNC2PRHCPFD Parse vehicles.json and the manifest in a scratch arena so the vehicle arena holds only the assembly

## Why
Loading the assembly parses vehicles.json and the manifest into the arena that keeps the result, so the vehicle arena peaks at 44.7 MB for an assembly of a few hundred KB.

## Done-when
- the parse trees are made in a scratch arena freed after the load, and the vehicle arena holds only the typed vehicle and the assembly
- LOAD_BYTES is measured again and lowered, and its test still bounds it

## Notes
TODO
