---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - BR
  - claude
created: 2026-12-16
awaiting: owner
success_criteria:
  - 'Slopes, bumps and kerbs on the proving ground have gates on the 4x4 at the game''s step: it climbs, holds and descends within stated bounds, and kerbs strike without tunnelling or launch'
  - Jumps and landings, level, tilted and on three wheels or one side, stay within sink, finiteness and settle bounds
  - Rollover happens where physics says it should, and a recovery (reset or self-righting, as decided) is gated
  - A wheel-joint failure mode is reproduced in a test, with its conditions recorded, before any superseding decision plans cast-based wheels
  - The automatic gearbox holds its gear while the driven wheels are off the ground (B-DTCOKS3Q6YYFOX7M) and J1's lip speed is reconciled (B-FT6UP4XCLR5DH2AK)
---

# slice/rough-ground-and-air

## Purpose
Prove the 4x4 on rough ground and in the air: slopes, bumps and kerbs, jumps and landings, rollover and recovery; reproduce a wheel-joint failure in a test.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-EA6ZAZUCLD7INNAF Tilted and three-wheel landings, and rollover

### Why
TODO: the need or problem, and who has it.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
For S5b. W's landings were all level, four wheels at once. Drop the 4x4 rolled and pitched, onto three wheels and onto one side, and roll it over, with the same sink and finiteness bounds.


## Next
Held: the Goose line pauses once S5a is delivered (D-2KI4ZHH34JFLZM2U), so no code starts here. The design stays on the slice's branch; only the owner's word to resume the line lifts this.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-17 held by the pause of the Goose line
