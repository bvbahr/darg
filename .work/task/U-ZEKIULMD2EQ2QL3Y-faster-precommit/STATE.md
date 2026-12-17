---
phase: execute
parent: U-ICF7XXGQ3VCBUY5G
owner:
  - claude
created: 2026-12-17
success_criteria:
  - A commit whose staged change touches no C3 source, test, content or tool still runs every check that could fail on it, and the hook finishes well inside 120 s on this host (the time measured and recorded)
  - A staged change to src, content, a test or a task still gets the full check; a test of the hook shows each kind of change selects the checks it must
  - CI's mise run check is unchanged in what it enforces
---

# task/faster-precommit

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-Y2UDTWYPDHOPOYDG Shorten the pre-commit check: it rebuilds the format tool and every vehicle-sources scenario, so a commit takes minutes

### Why
TODO: the need or problem, and who has it.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
- W: the whole check outlasts an agent's 120 s tool timeout, so every W commit ran its hook in the background or was grouped


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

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
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
