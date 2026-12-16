---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you read, fetch or cache the vehicle sources
  - you add a task that reads the vehicle sources
  - you change the pin file or the cache layout
refs:
  - toolchain/vehicle-sources.json
  - mise-tasks/vehicle-sources
  - mise-tasks/vehicle-sources-prune
  - mise-tasks/vehicle-sources-test
supersedes:
  - D-ACWQZXRLGCVWNY6P
---

# D-HPCNBJNQ2VAZGZYY The C3 line keeps the verified, digest-keyed vehicle-source cache; what the game reads from it is the line's own call

## Context
The vehicle sources (D-VI6GHHVTED4CSCEW) may not enter the repo (D-JO7PNQYUUANSDMVD), and checks, tests and games in several worktrees and in CI read them while other fetches run on the same cache. D-ACWQZXRLGCVWNY6P put the fetch outside the game because Goose could not hash, gunzip, spawn or lock; that reason was Goose's. The fetch itself is a toolchain task, not Goose, and stays on the C3 branch.

## Decision
- A darg pin file names each source by commit or tag and sha256. The fetch task verifies every source into a cache outside the repo, keyed by digest, hashing what is cached again on each run; each digest is verified and replaced under its own lock, an entry is swapped in whole by one rename, and only an explicit prune deletes a replaced version.
- What the C3 game reads from that cache, and whether it checks what it reads, is for the C3 line's vehicle import to decide; the Goose line's limits do not bind it.

## Why
One verifier, running before any C3 build exists, serves the toolchain, the tests and the game alike. Readers in other worktrees and in CI may hold an entry while a fetch replaces it, so whatever language reads the cache must always find a whole entry, and one that resolved the old link must still find what it resolved.

## Consequences
- Every task that reads the sources depends on the fetch, and CI keys its cache on the pin file and the fetch script.
- Replaced versions pile up until `mise run vehicle-sources-prune`, which must never run while a game or a test reads the cache, since a reader may be part way through a version it deletes.
- Moving a pin is an edit to the pin file that the fetch checks for agreement between the two sources.
