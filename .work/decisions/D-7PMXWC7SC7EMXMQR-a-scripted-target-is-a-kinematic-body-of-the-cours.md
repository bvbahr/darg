---
status: accepted
date: 2026-12-16
read_if:
  - you add a body to the course world that is not ground
  - you change what a ray or an overlap may hit
  - you draw or follow a target
refs:
  - src/sim/course_world.pmr#step
  - src/sim/course_world.pmr#target_poses_at
  - src/sim/course_build.pmr#add_body
  - src/sim/queries.pmr#cast_down
---

# D-7PMXWC7SC7EMXMQR A scripted target is a kinematic body of the course world, non-contact ones with shape mask 0, and course queries ask for the elements only

## Context
Targets cross the course on scripted paths, some collidable (a pusher) and some not (a ghost to drive through), and the course's own checks (the census ray, the start's overlap) must not take a target for ground.

## Decision
- Each target is a kinematic body of the course's Box3D world, put at its path's pose at the next step before every step: by a target transform if it collides, by a plain transform if it does not.
- A non-contact target's shape filter has mask 0, rather than being a sensor. A target's shape has its own category; the course queries ask for the elements' category only.
- The sim's game loop steps this world beside the stand-in. A target's drawn pose is its body's blended previous and current pose, read as a heading; sim/targets keeps only the paths.

## Why
With mask 0 Box3D makes no pair, no continuous check and no query finds the shape, where a sensor would still be paired with what it overlaps and report events. Reading the drawn pose from the body keeps what is seen what is collided with, and a separate category means a target over a grid point or a start is never ground.

## Consequences
- A collidable target's path is refused at build when Box3D would clamp it (L-GAL4KD6JLOPY274P).
- A target must have sleep disabled, or a slow move leaves it asleep.