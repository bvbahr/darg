---
status: accepted
importance: structural
date: 2026-12-17
read_if:
  - you bind a new Box3D function or change the boundary checks
  - you bump Box3D
refs:
  - toolchain/sim-boundary.json
  - mise-tasks/boundary
  - mise-tasks/sim-symbols
  - src/tests/teardown/hooks.c3
---

# D-YFPQ5EF6GBBXZDT3 The simulation reaches Box3D only through one audited, fail-closed list that both boundary checks read

## Context
The simulation has to reach Box3D but nothing that touches a device, a renderer, the filesystem, a clock or a thread (D-F3G7J4PTL2L7V7IN). Box3D itself exposes clock, sleep, file, recording, profile and dump calls beside the pure ones. The Goose line imported its physics package whole and held only the forbidden roots, which admits any call newly declared in the binding.

## Decision
The Box3D functions darg may bind are one audited list in the shared boundary config, grouped with the reason for each group, and a list of functions refused by name. The source check allows an extern in src/physics only for a listed name and refuses a listing the binding no longer declares; the compiled check accepts as undefined only the listed names and a short audited set of C functions, each with its reason (libm, byte copies and compares, the allocator, a thread-local's address). A list that names a refused function stops both checks. Calls only a test needs, such as the allocator hooks the teardown test reads, are declared by that test and never listed.

## Why
Permission comes from what was read and listed, not from what happens to be declared, so a new clock or file call fails closed until someone audits it. Both checks read the one list, so they cannot disagree (L-CYPAOLSEX5DWXX3O). Keeping test-only calls off the list keeps it a statement of what the game may reach.

## Consequences
- Each binding a slice adds joins the list in a reasoned group, and both checks' tests show it refused before it is listed.
- A Box3D bump re-reads the refused names, since the library's own clock and threads sit past what either check sees (D-73CFM6YJXEGNM6FO).
