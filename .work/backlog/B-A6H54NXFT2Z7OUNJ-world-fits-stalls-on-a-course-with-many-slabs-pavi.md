---
created: 2026-12-17
---

# B-A6H54NXFT2Z7OUNJ world_fits stalls on a course with many slabs: paving_bytes is quadratic in its pavable slabs

## Why
paving_bytes visits every element for each pavable slab (Beside.of), so world_fits takes time quadratic in a course's slabs before it can refuse, on a start and on a reload alike: 16000 spaced slabs took about 20 s, 48000 over 3 minutes, on a course the loader reads (found in U-EKWG2J5MXETWYURO).

## Done-when
- a course the loader reads, with as many pavable slabs as the format allows, is refused or accepted by world_fits at a cost bounded linearly (or near it) in its elements, by a refusal at bounded cost or a scalable estimate
- a test over legal courses with many slabs holds the time or the work to that bound, and fails when the scan is quadratic again

## Notes
TODO
