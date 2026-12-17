---
status: accepted
importance: structural
date: 2026-12-17
read_if:
  - you create a Box3D world, in the game or a test
  - you change the world settings or the friction rule
refs:
  - src/sim/world.c3#create
  - mise-tasks/world-routes
  - mise-tasks/world-routes-test
  - src/tests/world_tests.c3
---

# D-TVSIFMAR4FP3YKBI Every world comes from one constructor that installs the validated settings and the product friction rule, held by a name check

## Context
Box3D mixes two shapes' friction through a callback set per world, and a world made without it silently mixes by the geometric mean (L-ZCWUYC5763RTFJCH), against the owner's tyre rule (D-G56RCNKVLOCELJNC). B installed the rule by convention at each call site, and the world settings (sub-steps, workers) were typed in a test helper.

## Decision
The sub-step and worker counts are content in the tuning document (owner's ruling 1a), refused by the loader outside the range Box3D would otherwise clamp silently. One constructor makes every world from those settings and installs the product rule. A name check refuses raw world creation and replacement of the rule anywhere but the constructor, the binding's declaration and named controls: B's default-mixing, post-creation and worker-probe controls, and W3.4's default-mixing control, which resets the rule on a world the constructor made. The check routes by the creation and setter names, not by the definition's callback field.

## Why
A forgotten call site would otherwise give the default mixing with no error, and only a patch scenario would notice. Raw creation is already confined to the listed files, so the field needs no route of its own, and reading Box3D's default from it does no harm. Settings in content keep the game and the tests on one copy of the step (D-WLIIH7NBQGAYV46D).

## Consequences
- A test that needs another rate, sub-step count, worker count, sleep or continuous setting copies the validated settings and overrides the field; it never fills a world definition itself.
- A new control that needs a world the constructor would not make joins the check's exceptions by name, with a negative test beside it.
