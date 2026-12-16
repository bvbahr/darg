---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - the job image comes from a registry whose limit the runners do not hit (a mirror of the same digest, or a pull with credentials)
  - the image stays pinned by digest
  - CI green
  - astra's review passes
---

# task/ci-image

## Purpose
Pull CI's job image from a mirror whose limit the shared runners do not hit, as the C3 line does

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-5MFXTDMMRGSKWMY2 Pull the CI job image where Docker Hub's anonymous limit cannot stop CI

### Why
From 20:30 on 2026-12-16 every CI run on every line failed in 15 s: Docker Hub refused the anonymous pull of the debian job image (toomanyrequests), so a PR could not be checked until the limit window passed.

### Done-when
- the job image comes from a registry whose limit the runners do not hit (a mirror of the same digest, or a pull with credentials)
- the image stays pinned by digest
- CI green

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- pomar.yml pulls public.ecr.aws/docker/library/debian at the same digest (8aa5a7bf…); the C3 line's c3.yml has pulled it since efd3f67, with green runs at 21:47 and 21:53 while Docker Hub's anonymous limit held
- CI green on 2775df9 with the image pulled from ECR Public; merged (#68)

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
- 2026-12-16 pomar.yml moved to ECR Public's mirror, as the C3 line did (efd3f67 on c3)
- 2026-12-17 phase execute → finalize
