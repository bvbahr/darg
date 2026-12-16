---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the documented first step succeeds on a host with global mise tools, and still refuses a project tool the lock does not check
  - CI and the hooks unchanged in what they enforce
---

# task/locked-setup

## Purpose
The documented first setup step works on a host with global mise tools, without loosening what the lock checks

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-BHJBRNZXU6N4I4XP The setup's locked install fails on a host with global mise tools

### Why
README asks for `mise trust && mise install --locked` before any task, but under --locked mise also resolves the user's global tools (gh, npm, node on this host), which no project lock lists, so the first command of the setup fails on any host with global mise tools. The hooks already avoid it by checking with an empty global config.

### Done-when
- the documented first step succeeds on a host with global mise tools, and still refuses a project tool the lock does not check
- CI and the hooks unchanged in what they enforce

### Notes
TODO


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
