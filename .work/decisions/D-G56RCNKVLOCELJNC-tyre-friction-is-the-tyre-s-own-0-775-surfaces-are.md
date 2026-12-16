---
status: accepted
date: 2026-12-16
read_if:
  - setting tyre or ground friction
  - authoring a course material
refs:
  - content/course/surfaces.json
supersedes:
  - D-D6H3QNYNRVQ63EBN
---

# D-G56RCNKVLOCELJNC Tyre friction is the tyre's own 0.775, surfaces are factors of dry asphalt

## Context
Box3D mixes two shapes' friction by a rule, and the line inherited the Goose rule: a 0.78 tyre multiplied by surfaces authored as absolute frictions, so dry asphalt gripped at 0.70 and no material's number meant what it said. The pomar line took the tyre's own figure with surfaces as factors.

## Decision
The tyre's friction is the mean of skelly's `wheel_205r16` peaks (lateral 0.75, longitudinal 0.80), 0.775, read from skelly's content; the mixing rule multiplies the two shapes' frictions; a surface's friction is its grip as a factor of dry asphalt's, which is 1.0.

## Why
The owner's call (sheet c3-m1-calls, tyre-friction, 2026-12-16), matching the pomar line. A tyre's figure is read from the vehicle's own data rather than tuned against one fixture, and a surface is authored once against a fixed reference, so a second vehicle brings its own tyre and every surface holds. Multiply and not Box3D's default: the default takes roughly the square root of every contrast, and on a 0.4 patch under a 0.78 tyre the Goose run measured 3.13 m/s² under multiply against 3.06 predicted, 4.84 under the default.

## Consequences
The factors keep the grips the course meant for wet, gravel, ice, dirt and rubble; dry asphalt, concrete and the targets grip at the tyre's own figure, so nothing grips better than the tyre does on the reference road. W recomputes its friction-based predictions under this rule, never a gate's threshold; S3 checks the factors against a reference of 1.0.
