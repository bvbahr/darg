---
created: 2026-12-16
---

# B-BJUSX2YU7N7JEEFB Draw the spare wheel on its carrier by the assembly's seating rule

## Why
The vehicle's look draws only the placed parts; the assembly seats the stowed spare by a rule in src/content/assembly.pmr that the look must not copy, so the look shows the carrier empty.

## Done-when
- the seating rule takes a placements Site and the two sidecars, and the assembly and the look share it
- the drawn spare sits where the assembly's chassis mass puts it

## Notes
TODO
