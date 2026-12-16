---
phase: finalize
parent: U-GO4FAHXPAJENBQ6G
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - A GNU tar reader in src/content, limited to the subset S2's DESIGN.md names, indexes the real pinned pack archive (3649 files, 5 directories skipped, one named entry's digest matched), and in-memory archives cover a GNU long name and each refusal DESIGN.md lists, every refusal naming the entry and the field
  - The loader reads the vehicle pack from the digest-verified archive through std gzip and that reader, with no unpacked copy; the temporary system-tar helper and its CI step are gone
  - The golden (mass, centre, inertia) is a committed minimal fixture with its generator, its provenance (both pins, the generator's path and digest) and a REUSE annotation carrying the release's licence and credits, and the assembly test reads it instead of constants, within 0.1 kg, 1 mm and 0.5 %
  - The pull request into pomar is merged after an astra review
---

# task/pack-tar-reader-golden

## Purpose
S2's assembly reads the vehicle pack and is tested against skelly's own figures. Reading the digest-verified archive itself leaves no unpacked copy to drift from it, and a fixture from skelly's code tests the port against the original, not against itself.

## Scope
In: the tar reader, the loader through gzip and the reader, the removal of the system-tar helper, the golden fixture with its generator and annotation.
Out: the assembly itself and anything drawn.

## Context & constraints
The owner decided on 2026-12-16 that S1's fetch step verifies the archive and pomar reads it directly. std has gzip and CRC-32 but no SHA-256.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Waiting on the astra review of the draft PR into pomar; then merge.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Reader: the pinned archive indexes to 3649 files and 5 directories, and classic_4x4.placements.json (11732 bytes) has the CRC-32 the system tar's extracted entry has (e14c4ef4); src/content/tar_test.pmr covers the long name and each refusal, each naming entry and field.
- Loader: assets/cache.pmr inflates the verified archive through std gzip into the reader; tools/unpack-vehicle-pack and its CI step are gone.
- Golden: tools/skelly-golden/classic_4x4.test.ts ran at skelly 2fef84e1 with skelly-assets v0.19.0 and wrote figures identical to the Goose fixture's; it writes the fixture itself, provenance and its own digest included, so a pin bump regenerates it with no hand step; the fixture is beside it, annotated CC-BY-NC-SA-4.0 for Bjorn Roberg; tools/reuse --include-submodules lint passes.
- tools/pomar test src: 583 passed, 0 failed, with DARG_REQUIRE_VEHICLE_SOURCES=1; tools/check and tools/test-check-imports pass.
- #26 merged (74a4471) after astra review 1 (three Medium, three Low, fixed) and re-review 2 (ready, one Low fixed); CI green

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: std has no SHA-256, so a test's digest of an entry is a CRC-32 and its length; a std digest would let the tests match the fetch step's. → L-CX5FZW2CLUG6IQUQ

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 reader, loader and golden done; draft PR opened
- 2026-12-16 phase execute → finalize
