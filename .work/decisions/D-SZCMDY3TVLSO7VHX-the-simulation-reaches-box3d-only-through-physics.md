---
status: accepted
date: 2026-12-16
read_if:
  - you change the import check or sim-physics.txt
  - you bump pomar
  - you add a Box3D call the sim needs
refs:
  - tools/check-imports.py#check_physics
  - tools/check-imports.py#backstop
  - toolchain/sim-physics.txt
---

# D-SZCMDY3TVLSO7VHX The simulation reaches Box3D only through physics/box3d, and the import check guards accident, not adversarial source

## Context
D-UNQS4ACRPKGABQ33 closes the simulation's reach to its own trees and the listed std. The simulation now has to call Box3D, and the import check had to be shown to hold without pretending to stop source written to fool it.

## Decision
The simulation reaches Box3D only through physics/box3d, by one importer-relative path, and toolchain/sim-physics.txt lists that module with its libraries and every Box3D function it declares; anything else the binding imports, links or declares is refused, as is a listed entry it no longer uses. The import check (tools/check-imports.py) guards against accidental reach and against pomar bumps, not against source deliberately obfuscated to fool it: its lexical reading is the fast first line that names file and line, the admitted files built alone by pomar into C and held to the lists are the authority, and code review is the defence against adversarial source. This refines D-UNQS4ACRPKGABQ33.

## Why
A path listed once and spelled one way leaves nothing to alias, and naming each Box3D function keeps its timer and allocation hooks out until read. A lexer copied from the compiler drifts from it: six review rounds each found one more case (a raw string's first newline, a bare CR, a malformed \x escape, comments inside directives), so the compiler's own emitted C is taken as the backstop instead of copying more of its lexer.

## Consequences
- A pomar bump re-runs the backstop; a new emitted runtime function fails it until read and listed (the first catch was rt_str_eq).
- A hand-written lexical rule is added only for a message that names a line, never as the guard.
