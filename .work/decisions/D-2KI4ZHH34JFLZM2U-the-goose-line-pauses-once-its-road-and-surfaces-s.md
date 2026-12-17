---
status: accepted
importance: structural
date: 2026-12-17
read_if:
  - starting or resuming Goose work after the road and surfaces slice
  - deciding which language line darg continues in
refs:
  - .work/milestone/U-CYOKJ7DQOPD7RTFN-physics-and-vehicles/PLAN.md
---

# D-2KI4ZHH34JFLZM2U The Goose line pauses once its road and surfaces slice is delivered

## Context
Three lines build the same game, and all three compete for the same owner's attention. The preliminary comparison of the languages is in, with the owner's ratings.

## Decision
The owner's call (2026-12-17): the Goose line finishes S5a, road and surfaces, and then pauses. pomar and C3 carry on.

## Why
Goose is the language the owner finds least nice to work with, and C cannot call back into it. The owner weighs two-way C calls heavily, and the limit puts Box3D's contact filters and pre-solve hooks out of the Goose package's reach.

S5a is finished first to leave a tested road-handling baseline whose feel the owner has judged. Its remaining gate decisions, steering and tyre-grip work, defaults and owner drive are the accepted price; no further envelope slice is taken on.

The strongest argument against is safety: Goose rejected every stale-memory case tried at compile time, and C3 let the most through. The exercise also favoured callbacks and testing, and its three coders were runs of one model. These are reasons to pause Goose rather than scrap it.

## Consequences
- S5b and S5c keep their approved designs and start no code; S6 waits with them, so the milestone stays open.
- The evaluation of Goose no longer waits for the milestone's close. It is written from what the line has learned by the end of S5a.
