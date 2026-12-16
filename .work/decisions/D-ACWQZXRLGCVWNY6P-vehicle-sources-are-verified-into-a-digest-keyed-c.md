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
  - src/sources.goose#locate
---

# D-ACWQZXRLGCVWNY6P Vehicle sources are verified into a digest-keyed cache and swapped in whole

## Context
The vehicle sources (D-VI6GHHVTED4CSCEW) may not enter the repo (D-JO7PNQYUUANSDMVD), Goose cannot hash, gunzip or spawn, and checks, tests and games read the sources while other fetches run on the same cache.

## Decision
A darg pin file names each source by commit or tag and sha256. A fetch outside Goose verifies every source into a cache keyed by digest, hashing what is cached again on each run and keeping each pack's archive to check its extracted tree against. Each digest is verified and replaced under its own lock; an entry is a link to a complete version, swapped in by one rename. A fetch never deletes a version it replaced; an explicit prune does, while nothing reads the cache.

## Why
The game cannot check what it reads, so it reads only what the fetch it depends on has just verified. Readers cannot lock from Goose, so they must always find a whole entry, and one that resolved the old link must still find what it resolved.

## Consequences
- Every task that reads the sources depends on the fetch; CI keys its cache on the pin file and the fetch script.
- Replaced versions pile up until `mise run vehicle-sources-prune`.
- Moving a pin is an edit to `toolchain/vehicle-sources.json` that the fetch checks for agreement between the two sources.
