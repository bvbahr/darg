---
date: 2026-12-16
read_if:
  - you read a document that expands (repeats, paths, routes)
  - you bound a time, a speed or a reach in content
refs:
  - src/sim/target_path.pmr#Path.build
  - src/content/course/part.pmr
  - src/content/course/route.pmr#check_route
---

# L-NJ5I5ZX6W4ZS7FH4 A bound on authored content holds only where the content is used: in the form it expands to, in whole steps, and at the pose it takes

## Observation
- A stage boundary is a time, and no tolerance on a comparison of seconds is sound for every accepted duration: a 1e-6 slack snapped a 59.99999 m/s leg a step early, and 1e-20 m/s overflowed the step range. A timeline made integer by construction (each duration rounded to whole steps once, at build), with speed and period bounded at load, has neither.
- A limit on what a document may expand to has to be checked before the expansion is allocated: a loader that refused an over-long repeat only after making every copy could be made to exhaust its arena with a document under the size limit. Repeats are counted first.
- A bound on a body's reach has to be checked at the pose the body will have, its heading included, and through a turn in place: a point of a turning body is furthest out where it lines up with the line from the origin, which is at neither end of the turn.

## Why it matters
Each slip passed a check that looked sound on the authored form (seconds, the unexpanded document, the pose at the waypoints) and failed on the form the code runs. Review found each; a new content bound is worth the same three questions: in what unit, after what expansion, at what pose.
