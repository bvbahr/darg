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

# D-TVSIFMAR4FP3YKBI Every world but a named control's comes from one constructor that installs the validated settings and the product friction rule, held by a name check

## Context
Box3D mixes two shapes' friction through a callback set per world, and a world made without it silently mixes by the geometric mean (L-ZCWUYC5763RTFJCH), against the owner's tyre rule (D-G56RCNKVLOCELJNC). B installed the rule by convention at each call site, and the world settings (sub-steps, workers) were typed in a test helper.

## Decision
The sub-step and worker counts are content in the tuning document (owner's ruling 1a). The loader refuses a sub-step count under one and a worker count outside Box3D's own bound of 1 to 32, both of which Box3D would clamp without a sign, and a sub-step count over 1000, a ceiling of darg's own set far below where the solver's synchronisation indices would wrap. One constructor makes every world from those settings and installs the product rule, but for the controls named below, which need a world it would not make. A name check refuses raw world creation in every file but the constructor's, the binding's declaration and B's friction tests (the default-mixing, post-creation and worker-probe controls), and replacement of the rule in every file but the binding's declaration, B's friction tests and W3.4's brake tests (its default-mixing control, which resets the rule on a world the constructor made). The exceptions are granted per file, so what a permitted file does beyond its controls is held by review, not by the check. The check routes by the creation and setter names, not by the definition's callback field.

## Why
A forgotten call site would otherwise give the default mixing with no error, and only a patch scenario would notice. A clamped count would make a run differ from its settings unseen, and a wrapped index could hang a solve. A per-file check is what a name scan can hold; telling one function from another in a file would need the compiler. Raw creation is already confined to the listed files, so the field needs no route of its own, and reading Box3D's default from it does no harm. Settings in content keep the game and the tests on one copy of the step (D-WLIIH7NBQGAYV46D).

## Consequences
- A test that needs another rate, sub-step count, worker count, sleep or continuous setting copies the validated settings and overrides the field, and fills no world definition itself; only a control of the next point does.
- A new control that needs a world the constructor would not make puts its file among the check's exceptions, with a negative test beside it, and a review of that file holds that only the control uses the route.
